import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, readdirSync, realpathSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import test, { type TestContext } from "node:test";
import { fileURLToPath } from "node:url";

const hookPath = join(dirname(fileURLToPath(import.meta.url)), "personal-notify-default-branch-change.sh");

const createRepo = (t: TestContext) => {
  const dir = realpathSync(mkdtempSync(join(tmpdir(), "notify-default-branch-change-")));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  const repo = join(dir, "repo");
  const temp = join(dir, "tmp");
  mkdirSync(repo);
  mkdirSync(temp);

  // 手元の Git の設定やフックに左右されないようにする
  const env = {
    ...process.env,
    TMPDIR: temp,
    GIT_CONFIG_GLOBAL: "/dev/null",
    GIT_CONFIG_SYSTEM: "/dev/null",
    GIT_AUTHOR_NAME: "test",
    GIT_AUTHOR_EMAIL: "test@example.com",
    GIT_COMMITTER_NAME: "test",
    GIT_COMMITTER_EMAIL: "test@example.com",
  };
  const sh = (command: string, cwd = repo) => {
    const result = spawnSync("bash", ["-c", command], { cwd, env, encoding: "utf8" });
    assert.equal(result.status, 0, result.stderr);
  };
  const runHook = (event: string, cwd: string) => {
    const result = spawnSync(hookPath, {
      env,
      encoding: "utf8",
      input: JSON.stringify({ hook_event_name: event, tool_use_id: "toolu_1", cwd }),
    });
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stderr, "");
    return result.stdout;
  };
  // コマンドの前後でフックを実行し、伝えられたファイルを返す
  const run = (command: string, { cwd = repo, event = "PostToolUse" } = {}) => {
    assert.equal(runHook("PreToolUse", cwd), "");
    sh(command, cwd);
    const stdout = runHook(event, cwd);
    assert.deepEqual(
      readdirSync(temp).flatMap((name) => readdirSync(join(temp, name))),
      [],
    );
    if (stdout === "") return [];
    const output = JSON.parse(stdout).hookSpecificOutput;
    assert.equal(output.hookEventName, event);
    return output.additionalContext.split("\n\n")[0].split("\n").slice(1).sort();
  };

  writeFileSync(join(repo, "a.txt"), "a\n");
  writeFileSync(join(repo, "b.txt"), "b\n");
  writeFileSync(join(repo, ".gitignore"), "ignored.txt\n");
  sh("git init -q -b main && git add . && git commit -qm init && git remote add origin https://example.com/repo.git");
  return { repo, sh, run };
};

test("デフォルトブランチでの変更を、書き方によらず伝える", (t) => {
  const { run } = createRepo(t);
  assert.deepEqual(run("echo x >> a.txt"), ["a.txt"]);
  assert.deepEqual(run("python3 -c \"open('b.txt', 'w').write('x')\""), ["b.txt"]);
  assert.deepEqual(run("mkdir -p 'new dir' && echo x > 'new dir/日本語.txt'"), ["new dir/日本語.txt"]);
  assert.deepEqual(run("rm a.txt && ln -s b.txt link"), ["a.txt", "link"]);
});

test("失敗したコマンドによる変更も伝える", (t) => {
  const { run } = createRepo(t);
  assert.deepEqual(run("echo x >> a.txt", { event: "PostToolUseFailure" }), ["a.txt"]);
});

test("元からある変更は、内容が変わったときだけ伝える", (t) => {
  const { sh, run } = createRepo(t);
  sh("echo x >> a.txt; echo x > new.txt");
  assert.deepEqual(run("cat a.txt"), []);
  assert.deepEqual(run("git add a.txt"), []);
  assert.deepEqual(run("echo y >> a.txt"), ["a.txt"]);
  assert.deepEqual(run("git restore --staged --worktree a.txt && rm new.txt"), []);
});

test("特殊な名前のファイルがあっても、変更を伝える", (t) => {
  const { sh, run } = createRepo(t);
  sh("echo x > '\"draft.txt'; echo x > ./-dash.txt; ln -s a.txt ./-link; echo x > z.txt");
  assert.deepEqual(run("echo y > z.txt"), ["z.txt"]);
  assert.deepEqual(run("echo y > ./-dash.txt; ln -sfn b.txt ./-link"), ["-dash.txt", "-link"]);
  assert.deepEqual(run("echo y > '\"draft.txt'"), ['"draft.txt']);
});

test("実行後のフックが動かずに残った古い記録を消す", (t) => {
  const { repo, sh, run } = createRepo(t);
  const snapshots = join(dirname(repo), "tmp", `claude-default-branch-change-${process.getuid?.()}`);
  sh(`mkdir ${snapshots} && touch -t 202001010000 ${snapshots}/toolu_old`);
  assert.deepEqual(run("true"), []);
});

test("gitignore されたファイルの変更は伝えない", (t) => {
  const { run } = createRepo(t);
  assert.deepEqual(run("echo x > ignored.txt"), []);
});

test("作業ブランチと linked worktree での変更は伝えない", (t) => {
  const { repo, sh, run } = createRepo(t);
  assert.deepEqual(run("git worktree add -q -b add-foo .wt/add-foo && echo x > .wt/add-foo/a.txt"), []);
  const worktree = join(repo, ".wt/add-foo");
  assert.deepEqual(run("echo y > a.txt", { cwd: worktree }), []);
  assert.deepEqual(run("echo y > ../../a.txt", { cwd: worktree }), ["a.txt"]);
  sh("git switch -qc add-bar");
  assert.deepEqual(run("echo z > a.txt"), []);
});

test("HEAD が動いたときは伝えない", (t) => {
  const { run } = createRepo(t);
  assert.deepEqual(run("echo x >> a.txt; git commit -qm change b.txt --allow-empty"), []);
});

test("リポジトリの外と、リモートがないリポジトリでは何もしない", (t) => {
  const { repo, sh, run } = createRepo(t);
  assert.deepEqual(run("true", { cwd: dirname(repo) }), []);
  sh("git remote remove origin");
  assert.deepEqual(run("echo x >> a.txt"), []);
});

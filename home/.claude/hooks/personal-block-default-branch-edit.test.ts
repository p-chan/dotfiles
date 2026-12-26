import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, symlinkSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import test, { type TestContext } from "node:test";
import { fileURLToPath } from "node:url";

const hookPath = join(dirname(fileURLToPath(import.meta.url)), "personal-block-default-branch-edit.sh");

// 手元の Git の設定やフックに左右されないようにする
const env = { ...process.env, GIT_CONFIG_GLOBAL: "/dev/null", GIT_CONFIG_SYSTEM: "/dev/null" };

const git = (cwd: string, ...args: string[]) => {
  const result = spawnSync("git", ["-c", "user.name=test", "-c", "user.email=test@example.com", ...args], {
    cwd,
    env,
    encoding: "utf8",
  });
  assert.equal(result.status, 0, result.stderr);
};

const createDir = (t: TestContext) => {
  const dir = mkdtempSync(join(tmpdir(), "block-default-branch-edit-"));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  return dir;
};

const createRepo = (t: TestContext, { branch = "main", remote = true, commit = true } = {}) => {
  const repo = join(createDir(t), "repo");
  mkdirSync(repo);
  git(repo, "init", "--quiet", `--initial-branch=${branch}`);
  writeFileSync(join(repo, "a.txt"), "a\n");
  writeFileSync(join(repo, ".gitignore"), "ignored.txt\n");
  if (commit) {
    git(repo, "add", "a.txt", ".gitignore");
    git(repo, "commit", "--quiet", "-m", "init");
  }
  if (remote) git(repo, "remote", "add", "origin", "https://example.com/repo.git");
  return repo;
};

const isDenied = (path: string, key = "file_path") => {
  const result = spawnSync(hookPath, {
    env,
    encoding: "utf8",
    input: JSON.stringify({ tool_input: { [key]: path } }),
  });
  assert.equal(result.status, 0, result.stderr);
  if (result.stdout === "") return false;
  assert.equal(JSON.parse(result.stdout).hookSpecificOutput.permissionDecision, "deny");
  return true;
};

test("デフォルトブランチでの編集を拒否する", (t) => {
  const repo = createRepo(t);
  assert.equal(isDenied(join(repo, "a.txt")), true);
  assert.equal(isDenied(join(repo, "new.txt")), true);
  assert.equal(isDenied(join(repo, "new/dir/b.txt")), true);
  assert.equal(isDenied(join(repo, "a.ipynb"), "notebook_path"), true);
});

test("リポジトリの外からのシンボリックリンクは実体で判定する", (t) => {
  const repo = createRepo(t);
  const link = join(createDir(t), "link.txt");
  symlinkSync(join(repo, "a.txt"), link);
  assert.equal(isDenied(link), true);

  const linkedDir = join(createDir(t), "linked");
  mkdirSync(join(repo, "sub"));
  symlinkSync(join(repo, "sub"), linkedDir);
  assert.equal(isDenied(join(linkedDir, "new/dir/b.txt")), true);
  assert.equal(isDenied(join(linkedDir, "new/dir/ignored.txt")), false);
});

test("origin/HEAD があるときは、それをデフォルトブランチとして扱う", (t) => {
  const repo = createRepo(t, { branch: "develop" });
  assert.equal(isDenied(join(repo, "a.txt")), false);
  git(repo, "update-ref", "refs/remotes/origin/develop", "HEAD");
  git(repo, "symbolic-ref", "refs/remotes/origin/HEAD", "refs/remotes/origin/develop");
  assert.equal(isDenied(join(repo, "a.txt")), true);
  git(repo, "switch", "--quiet", "-c", "main");
  assert.equal(isDenied(join(repo, "a.txt")), false);
});

test("作業ブランチと linked worktree での編集を許可する", (t) => {
  const repo = createRepo(t);
  git(repo, "worktree", "add", "--quiet", "-b", "add-foo", ".wt/add-foo");
  assert.equal(isDenied(join(repo, ".wt/add-foo/a.txt")), false);
  assert.equal(isDenied(join(repo, "a.txt")), true);
  git(repo, "switch", "--quiet", "-c", "add-bar");
  assert.equal(isDenied(join(repo, "a.txt")), false);
});

test("gitignore されたファイルとリポジトリの外のファイルを許可する", (t) => {
  const repo = createRepo(t);
  assert.equal(isDenied(join(repo, "ignored.txt")), false);
  assert.equal(isDenied(join(repo, ".git/info/exclude")), false);
  assert.equal(isDenied(join(createDir(t), "a.txt")), false);
});

test("作りたてのリポジトリを許可する", (t) => {
  assert.equal(isDenied(join(createRepo(t, { remote: false }), "a.txt")), false);
  assert.equal(isDenied(join(createRepo(t, { commit: false }), "a.txt")), false);
});

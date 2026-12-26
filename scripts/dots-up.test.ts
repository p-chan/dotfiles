import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdir, mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const dotsPath = join(dirname(fileURLToPath(import.meta.url)), "../bin/dots");

// 実際の環境を更新しないよう、dots up が呼ぶコマンドをすべてスタブに置き換えて実行する
async function runDotsUp(
  termProgram: string,
  outdatedCasks: string[],
  { outdatedStatus = 0, audioBundleIds = [] as string[], audioStatus = 0, input = "" } = {},
) {
  const root = await mkdtemp(join(tmpdir(), "dots-up-"));
  try {
    const binDir = join(root, "bin");
    const logPath = join(root, "log");
    await mkdir(binDir);
    await writeFile(logPath, "");

    for (const name of ["brew", "mise", "gh", "claude", "softwareupdate", "sudo", "swift"]) {
      await writeFile(
        join(binDir, name),
        `#!/bin/bash
# swift は音声を使用中のアプリの取得にだけ使う。引数が複数行のコードなので記録しない
if [ "${name}" = "swift" ]; then
  echo "swift" >> "$COMMAND_LOG"
  printf '%s' "$AUDIO_BUNDLE_IDS"
  exit "$AUDIO_STATUS"
fi
if [ "${name} $1" = "mise bootstrap" ]; then
  echo "skip=$HOMEBREW_BUNDLE_CASK_SKIP" >> "$COMMAND_LOG"
fi
printf '%s\\n' "${name} $*" >> "$COMMAND_LOG"
if [ "${name} $1" = "brew outdated" ]; then
  printf '%s' "$OUTDATED_CASKS"
  exit "$OUTDATED_STATUS"
fi
`,
        { mode: 0o755 },
      );
    }

    const result = spawnSync("zsh", ["-f", dotsPath, "up"], {
      encoding: "utf8",
      input,
      env: {
        HOME: root,
        PATH: `${binDir}:/usr/bin:/bin`,
        DOTFILES_DIR: root,
        TERM_PROGRAM: termProgram,
        COMMAND_LOG: logPath,
        OUTDATED_CASKS: outdatedCasks.map((cask) => `${cask}\n`).join(""),
        OUTDATED_STATUS: String(outdatedStatus),
        AUDIO_BUNDLE_IDS: audioBundleIds.map((id) => `${id}\n`).join(""),
        AUDIO_STATUS: String(audioStatus),
      },
    });
    const commands = (await readFile(logPath, "utf8")).trim().split("\n");
    return { ...result, commands };
  } finally {
    await rm(root, { recursive: true, force: true });
  }
}

test("Rex の中で Rex のアップデートがあるときは、何も更新せずに終了する", async () => {
  for (const casks of [["rex-app"], ["cra", "rex-app", "zed"]]) {
    const result = await runDotsUp("rex", casks);
    assert.equal(result.status, 1);
    assert.match(result.stderr, /Terminal\.app/);
    assert.deepEqual(result.commands, ["brew update", "brew outdated --cask --quiet"]);
  }
});

test("Rex の中でも Rex のアップデートがなければ更新する", async () => {
  for (const casks of [[], ["cra"], ["rex-app-other"], ["cra", "rex-app-other"]]) {
    const result = await runDotsUp("rex", casks);
    assert.equal(result.status, 0, result.stderr);
    assert.ok(result.commands.includes("brew upgrade --yes"));
  }
});

test("Terminal.app では Rex のアップデートがあっても更新する", async () => {
  const result = await runDotsUp("Apple_Terminal", ["rex-app"]);
  assert.equal(result.status, 0, result.stderr);
  assert.ok(result.commands.includes("brew upgrade --yes"));
});

test("Rex の中でアップデートの有無を確認できないときは、更新せずに終了する", async () => {
  const result = await runDotsUp("rex", [], { outdatedStatus: 1 });
  assert.equal(result.status, 1);
  assert.ok(result.commands.includes("brew outdated --cask --quiet"));
  assert.ok(!result.commands.includes("brew upgrade --yes"));
});

const craAudio = ["com.example.music", "dk.kildahl.cra.helper"];

test("Cra が音声を使用中に Cra の更新を断ると、Cra だけを除いて更新する", async () => {
  for (const input of ["n\n", "\n", ""]) {
    const result = await runDotsUp("Apple_Terminal", ["cra", "slack", "zed"], { audioBundleIds: craAudio, input });
    assert.equal(result.status, 0, result.stderr);
    assert.match(result.stdout, /Cra を更新しますか/);
    assert.ok(result.commands.includes("brew upgrade --yes --formula"));
    assert.ok(result.commands.includes("brew upgrade --yes --cask slack zed"));
    assert.ok(!result.commands.includes("brew upgrade --yes"));
    assert.ok(result.commands.includes("skip=cra"));
    assert.ok(result.commands.includes("claude update"));
  }
});

test("Cra の更新を断ったとき、ほかに更新する cask がなければ cask を更新しない", async () => {
  const result = await runDotsUp("Apple_Terminal", ["cra"], { audioBundleIds: craAudio, input: "n\n" });
  assert.equal(result.status, 0, result.stderr);
  assert.deepEqual(
    result.commands.filter((command) => command.startsWith("brew upgrade")),
    ["brew upgrade --yes --formula"],
  );
});

test("Cra が音声を使用中でも、Cra の更新を承諾すればすべて更新する", async () => {
  const result = await runDotsUp("Apple_Terminal", ["cra"], { audioBundleIds: craAudio, input: "y\n" });
  assert.equal(result.status, 0, result.stderr);
  assert.ok(result.commands.includes("brew upgrade --yes"));
  assert.ok(result.commands.includes("skip="));
});

test("Cra が音声を使っていなければ、確認せずに更新する", async () => {
  const result = await runDotsUp("Apple_Terminal", ["cra"], {
    audioBundleIds: ["com.example.music", "dk.kildahl.crayon"],
  });
  assert.equal(result.status, 0, result.stderr);
  assert.doesNotMatch(result.stdout, /Cra を更新しますか/);
  assert.ok(result.commands.includes("brew upgrade --yes"));
});

test("Cra のアップデートがなければ、音声の使用状況を調べない", async () => {
  const result = await runDotsUp("Apple_Terminal", ["zed"], { audioBundleIds: craAudio });
  assert.equal(result.status, 0, result.stderr);
  assert.ok(!result.commands.includes("swift"));
  assert.ok(result.commands.includes("brew upgrade --yes"));
});

test("音声の使用状況を取得できないときは、Cra を更新するか確認する", async () => {
  const result = await runDotsUp("Apple_Terminal", ["cra"], { audioStatus: 1, input: "n\n" });
  assert.equal(result.status, 0, result.stderr);
  assert.match(result.stdout, /確認できませんでした/);
  assert.ok(result.commands.includes("skip=cra"));
});

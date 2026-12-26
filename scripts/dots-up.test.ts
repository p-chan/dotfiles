import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdir, mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const dotsPath = join(dirname(fileURLToPath(import.meta.url)), "../bin/dots");

// 実際の環境を更新しないよう、dots up が呼ぶコマンドをすべてスタブに置き換えて実行する
async function runDotsUp(termProgram: string, outdatedCasks: string[], outdatedStatus = 0) {
  const root = await mkdtemp(join(tmpdir(), "dots-up-"));
  try {
    const binDir = join(root, "bin");
    const logPath = join(root, "log");
    await mkdir(binDir);
    await writeFile(logPath, "");

    for (const name of ["brew", "mise", "gh", "claude", "softwareupdate", "sudo"]) {
      await writeFile(
        join(binDir, name),
        `#!/bin/bash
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
      env: {
        HOME: root,
        PATH: `${binDir}:/usr/bin:/bin`,
        DOTFILES_DIR: root,
        TERM_PROGRAM: termProgram,
        COMMAND_LOG: logPath,
        OUTDATED_CASKS: outdatedCasks.map((cask) => `${cask}\n`).join(""),
        OUTDATED_STATUS: String(outdatedStatus),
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
  const result = await runDotsUp("rex", [], 1);
  assert.equal(result.status, 1);
  assert.ok(result.commands.includes("brew outdated --cask --quiet"));
  assert.ok(!result.commands.includes("brew upgrade --yes"));
});

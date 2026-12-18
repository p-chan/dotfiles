import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdir, mkdtemp, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const scriptPath = join(dirname(fileURLToPath(import.meta.url)), "../home/.ssh/bin/hint-1password-agent");

// ssh-add を指定した終了コードで終わるスタブに差し替えて実行する
async function runHint(options: { installed: boolean; sshAddCode: number }) {
  const home = await mkdtemp(join(tmpdir(), "hint-1password-agent-"));
  try {
    const stubDir = join(home, "stub");
    await mkdir(stubDir);
    await writeFile(join(stubDir, "ssh-add"), `#!/bin/sh\nexit ${options.sshAddCode}\n`, {
      mode: 0o755,
    });
    if (options.installed) {
      await mkdir(join(home, "Library/Group Containers/2BUA8C4S2C.com.1password/t"), {
        recursive: true,
      });
    }

    const result = spawnSync(scriptPath, {
      env: { HOME: home, PATH: `${stubDir}:/usr/bin:/bin` },
      encoding: "utf8",
    });
    if (result.error) throw result.error;
    return { code: result.status, stderr: result.stderr };
  } finally {
    await rm(home, { recursive: true });
  }
}

test("hint-1password-agent", async (t) => {
  await t.test("shows a hint when the agent is unreachable", async () => {
    const result = await runHint({ installed: true, sshAddCode: 2 });
    assert.equal(result.code, 1);
    assert.match(result.stderr, /^hint: .*Is 1Password running\?\n$/);
  });

  for (const sshAddCode of [0, 1]) {
    await t.test(`stays silent when ssh-add exits with ${sshAddCode}`, async () => {
      assert.deepEqual(await runHint({ installed: true, sshAddCode }), { code: 1, stderr: "" });
    });
  }

  await t.test("stays silent when 1Password is not installed", async () => {
    assert.deepEqual(await runHint({ installed: false, sshAddCode: 2 }), { code: 1, stderr: "" });
  });
});

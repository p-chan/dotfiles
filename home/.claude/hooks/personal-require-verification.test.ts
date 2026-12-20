import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, readFileSync } from "node:fs";
import { mkdtemp, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { delimiter, dirname, join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const hookPath = join(dirname(fileURLToPath(import.meta.url)), "personal-require-verification.ts");
const UNVERIFIED = "反映されるかは確かめていません。";
const NG = '{"ok": false, "reason": "設定を読んで確かめられます"}';

// 判定の出力を固定した偽の claude を PATH に置いて hook を実行する
async function runHook(
  input: unknown,
  { stdout = NG, status = 0 } = {},
): Promise<{ output: { decision: string; reason: string } | null; judged: string | null }> {
  const dir = await mkdtemp(join(tmpdir(), "require-verification-"));
  try {
    const received = join(dir, "received");
    await writeFile(join(dir, "stdout"), stdout);
    await writeFile(join(dir, "claude"), `#!/bin/sh\ncat > "${received}"\ncat "${dir}/stdout"\nexit ${status}\n`, {
      mode: 0o755,
    });
    const result = spawnSync(hookPath, [], {
      encoding: "utf8",
      env: { ...process.env, PATH: `${dir}${delimiter}${process.env["PATH"]}` },
      input: typeof input === "string" ? input : JSON.stringify(input),
    });
    if (result.error) throw result.error;
    assert.equal(result.status, 0);
    return {
      output: result.stdout === "" ? null : JSON.parse(result.stdout),
      judged: existsSync(received) ? readFileSync(received, "utf8") : null,
    };
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
}

const stop = (message: string, active = false) => ({
  hook_event_name: "Stop",
  stop_hook_active: active,
  last_assistant_message: message,
});

test("確かめられる事項が残っていれば、判定の理由を添えて差し戻す", async () => {
  const { output, judged } = await runHook(stop(UNVERIFIED));
  assert.equal(output?.decision, "block");
  assert.match(output?.reason ?? "", /^設定を読んで確かめられます\n\nユーザーに頼まれるのを待たずに/);
  assert.equal(judged, `<answer>\n${UNVERIFIED}\n</answer>`);
});

test("コードブロックで囲まれた判定も読み取る", async () => {
  const { output } = await runHook(stop(UNVERIFIED), { stdout: "```json\n" + NG + "\n```\n" });
  assert.equal(output?.decision, "block");
});

test("判定が ok なら通す", async () => {
  const { output, judged } = await runHook(stop(UNVERIFIED), { stdout: '{"ok": true, "reason": ""}' });
  assert.equal(output, null);
  assert.notEqual(judged, null);
});

test("未確認をうかがわせる言葉がなければ、判定せずに通す", async () => {
  assert.deepEqual(await runHook(stop("port は 4321 です。")), { output: null, judged: null });
});

test("差し戻したあとの回答は、判定せずに通す", async () => {
  assert.deepEqual(await runHook(stop(UNVERIFIED, true)), { output: null, judged: null });
});

test("判定に失敗したら通す", async () => {
  assert.equal((await runHook(stop(UNVERIFIED), { status: 1 })).output, null);
  assert.equal((await runHook(stop(UNVERIFIED), { stdout: "判定できません" })).output, null);
});

test("壊れた入力や空の入力でも正常終了する", async () => {
  for (const input of ["", "{", "null", "{}"]) assert.equal((await runHook(input)).output, null);
});

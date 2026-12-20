import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { dirname, join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const hookPath = join(dirname(fileURLToPath(import.meta.url)), "personal-require-verification.ts");

function runHook(stdin: string): { decision?: string; reason?: string } | null {
  const result = spawnSync(hookPath, [], { input: stdin, encoding: "utf8" });
  if (result.error) throw result.error;
  assert.equal(result.status, 0);
  return result.stdout.trim() === "" ? null : JSON.parse(result.stdout);
}

const stop = (message: string, extra: Record<string, unknown> = {}) =>
  runHook(
    JSON.stringify({ hook_event_name: "Stop", stop_hook_active: false, last_assistant_message: message, ...extra }),
  );

for (const message of [
  "実機でも直るかは未確認です。",
  "`yarn check` は実行していません（未検証）。",
  "CI の結果はまだ確認していません。",
  "プラグインと同時に動かせるかは、まだ確かめていません。",
  "接続先は確かめられていません。",
  "公式の情報は確認できておらず、第三者の記事によります。",
  "原因は調べていません。",
  "実際に呼び出す検証はしていません。",
  "本番では試していない。",
  "| 開発環境 | 未確認 |",
]) {
  test(`差し戻す: ${message}`, () => {
    assert.equal(stop(message)?.decision, "block");
  });
}

for (const message of [
  "すべてのテストが通ることを確認しました。",
  "ログを調べましたが、エラーは確認できませんでした。",
  "未確認の点はありません。",
  "未確認だった点の結果を表にまとめました。",
  "表の未確認は、すべて埋まりました。",
  "表示だけ確かめて、ボタンは押していません。",
  "文言を「未確認」に変えました。",
  "`未確認` というラベルを追加しました。",
  "> まだ確かめていません。\n\nこの点を確かめました。問題ありません。",
  "```\n未確認\n```\n\nこの内容を追記しました。",
]) {
  test(`通す: ${message.replaceAll("\n", " ")}`, () => {
    assert.equal(stop(message), null);
  });
}

test("該当する文だけを reason に挙げる", () => {
  const reason = stop("設定を変更しました。反映されるかは確かめていません。再起動してください。")?.reason ?? "";
  assert.match(reason, /^- 反映されるかは確かめていません。$/m);
  assert.doesNotMatch(reason, /設定を変更しました/);
});

test("該当する文が多いときは件数で省略する", () => {
  assert.match(stop("原因は未確認です。\n".repeat(7))?.reason ?? "", /^- ほか 2 件$/m);
});

test("差し戻しは 1 回だけにする", () => {
  assert.equal(stop("原因は未確認です。", { stop_hook_active: true }), null);
});

test("Stop 以外のイベントでは何もしない", () => {
  assert.equal(stop("原因は未確認です。", { hook_event_name: "SubagentStop" }), null);
});

test("壊れた入力や空の入力でも正常終了する", () => {
  for (const input of ["", "{", "null", "{}"]) assert.equal(runHook(input), null);
});

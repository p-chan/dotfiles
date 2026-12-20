#!/usr/bin/env node
// Claude Code の最終回答に「未確認」「確かめていません」などがあったら、今確かめられるものを確かめさせる hook。
// 確かめられるかどうかは、使えるツールや試したことを知っている Claude 自身に判断させる。

import { text } from "node:stream/consumers";

// 「確認していません」「確かめられていない」「検証はしておらず」など、確かめていない状態を表す言い回し。
// 「エラーは確認できませんでした」のように、確かめた結果を表すことがある形は含めない
const NOT_VERIFIED =
  /(?:確認|確かめ|検証|調べ|試し|テスト)(?:ること)?[はをも]?(?:まだ)?(?:し|でき|られ|行っ|行え|取れ)?て(?:い(?:ません|ない)|ません|ない|おらず)/;
// 「未確認の点はありません」のように、残っていないことを表す文は除く
const UNVERIFIED = /未(?:確認|検証)(?!だった|でした|[^。\n]*(?:ありません|ない|なし|なくな|埋ま|解消))/;
// reason に挙げる箇所の数と、各箇所の長さ
const MAX_EXCERPTS = 5;
const EXCERPT_LENGTH = 120;

// コードブロック、インラインコード、引用、かぎ括弧の中は、Claude 自身の報告ではないことが多いので取り除く
function stripQuoted(message: string): string {
  return message
    .replace(/^[ \t]*(`{3,}|~{3,})[^\n]*\n[\s\S]*?(?:^[ \t]*\1[ \t]*$|$(?![\s\S]))/gm, "")
    .replace(/`+[^`\n]*`+/g, "")
    .replace(/^[ \t]*>.*$/gm, "")
    .replace(/「[^」\n]*」/g, "");
}

export function findUnverified(message: string): string[] {
  return stripQuoted(message)
    .split(/(?<=。)|\n/)
    .map((sentence) => sentence.trim())
    .filter((sentence) => NOT_VERIFIED.test(sentence) || UNVERIFIED.test(sentence));
}

function stopReason(sentences: string[]): string {
  const items = sentences
    .slice(0, MAX_EXCERPTS)
    .map((s) => `- ${s.length > EXCERPT_LENGTH ? `${s.slice(0, EXCERPT_LENGTH)}…` : s}`);
  if (sentences.length > MAX_EXCERPTS) items.push(`- ほか ${sentences.length - MAX_EXCERPTS} 件`);
  return [
    "確かめていないことが回答に残っています。",
    ...items,
    "",
    "このうち、ファイルの読み取り、検索、隔離した環境での実行など、ユーザーの環境や外部のサービスに影響を与えずに確かめられるものは、ユーザーに頼まれるのを待たずに今確かめ、結果を報告してください。",
    "影響を与えるもの、ユーザーの判断や操作が必要なもの、完了を待っているものは、確かめずに、その理由を一言で伝えてください。",
    "未確認であることを隠したり、表現だけを変えたりしないでください。前の回答で伝えた内容は繰り返さず、確かめて変わったことだけを書いてください。",
  ].join("\n");
}

async function main(): Promise<void> {
  const input = JSON.parse(await text(process.stdin));
  // 差し戻しは 1 回だけにして、確かめられないときに繰り返さないようにする
  if (input?.hook_event_name !== "Stop" || input.stop_hook_active === true) return;
  if (typeof input.last_assistant_message !== "string") return;
  const sentences = findUnverified(input.last_assistant_message);
  if (sentences.length === 0) return;
  process.stdout.write(`${JSON.stringify({ decision: "block", reason: stopReason(sentences) })}\n`);
}

// 判定の関数をほかのスクリプトから import できるよう、直接実行されたときだけ動かす
if (import.meta.main) {
  try {
    await main();
  } catch {
    // hook の不具合でセッションを止めないよう、エラーでも正常終了する
  }
}

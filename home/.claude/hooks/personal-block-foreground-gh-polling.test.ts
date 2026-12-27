import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { dirname, join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const hookPath = join(dirname(fileURLToPath(import.meta.url)), "personal-block-foreground-gh-polling.sh");

const isDenied = (command: string, options: { run_in_background?: boolean } = {}) => {
  const result = spawnSync(hookPath, {
    encoding: "utf8",
    input: JSON.stringify({ tool_input: { command, ...options } }),
  });
  assert.equal(result.status, 0, result.stderr);
  if (result.stdout === "") return false;
  assert.equal(JSON.parse(result.stdout).hookSpecificOutput.permissionDecision, "deny");
  return true;
};

const waits = [
  "gh pr checks --watch",
  "gh pr checks 123 --watch --interval 10 2>&1 | tail -6 && gh pr merge 123 --squash",
  "gh pr checks 123 \\\n  --watch",
  "gh run watch 123 --exit-status",
  "gh -R OWNER/REPO run watch 123",
  "gh run -R OWNER/REPO watch 123",
  "gh --repo=OWNER/REPO pr checks 123 --watch",
  "gh pr checks 123 --watch>/dev/null",
  "gh pr checks 123 --watch=true",
  "while true; do if gh pr checks 123; then break; else sleep 10; fi; done",
  "while sleep 10; do gh pr checks 123 && break; done",
  "cd /tmp/repo && gh pr checks 123 --watch",
  "git push\ngh pr checks 123 --watch",
  "sleep 5; GH_PAGER= gh pr checks 123 --watch",
  "timeout 600 gh pr checks 123 --watch",
  "id=$(gh run list --json databaseId -q '.[0].databaseId'); gh run watch $id",
  "for i in 1 2 3; do gh pr checks 123 --watch; done",
  "for n in 1 2; do until gh pr checks $n; do :; done; sleep 10; done",
  "until gh pr checks 123 >/dev/null 2>&1; do sleep 10; done",
  'while [ "$(gh run view 123 --json status -q .status)" != completed ]; do sleep 10; done',
  'until [ "$(gh pr view 123 --json state -q .state)" = MERGED ]; do sleep 10; done',
  "while ! gh api repos/OWNER/REPO/deployments/1/statuses -q '.[0].state' | rg success; do sleep 10; done",
  "for i in $(seq 1 30); do\n  gh run list --limit 1\n  sleep 10\ndone",
];

test("フォアグラウンドでのポーリングを拒否する", () => {
  for (const command of waits) {
    assert.equal(isDenied(command), true, command);
    assert.equal(isDenied(command, { run_in_background: false }), true, command);
  }
});

test("バックグラウンドでのポーリングを許可する", () => {
  for (const command of waits) assert.equal(isDenied(command, { run_in_background: true }), false, command);
});

test("ポーリングではないコマンドを許可する", () => {
  for (const command of [
    "gh pr checks 123",
    "gh pr checks 123 --watch=false",
    "gh -R OWNER/REPO run view 123",
    "sleep 5; gh pr checks 123",
    "gh run view 123 --log-failed",
    "for n in 1 2; do gh pr checks $n; done",
    "until curl -s localhost:3000; do sleep 1; done",
    "until curl -s localhost:3000; do sleep 1; done; gh pr edit 123 --body-file a.md",
    "for i in 1 2 3; do git push && break; sleep 5; done\ngh pr create --title a --body b",
    "git commit -m 'fix: a\n\nwait\nfor hours' && sleep 5; gh pr checks 123",
    "rg 'gh run watch' home",
    "rg -- 'gh pr checks --watch' home",
    "git commit -m 'docs: gh pr checks --watch の説明を追加'",
  ]) {
    assert.equal(isDenied(command), false, command);
  }
});

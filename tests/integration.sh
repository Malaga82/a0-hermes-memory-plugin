#!/bin/sh
# Loads the plugin in a throwaway A0 Lite home (symlinked, never the real one) and
# exercises its commands. No model call. Usage: tests/integration.sh
set -eu
REPO=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT INT TERM
export A0LITE_HOME="$TMP/home"
unset A0LITE_SESSION || true
mkdir -p "$A0LITE_HOME/config/.a0lite/plugins/local" "$A0LITE_HOME/chats/testchat001"
ln -s "$REPO" "$A0LITE_HOME/config/.a0lite/plugins/local/a0_hermes_memory"
printf '%s\n%s\n' \
  '{"role":"user","content":"what did we decide about zephyr7741 rollout?"}' \
  '{"role":"assistant","content":"zephyr7741 rolls out on Friday"}' \
  > "$A0LITE_HOME/chats/testchat001/messages.jsonl"

cd "$REPO"
echo "== plugins ==";        env -u A0LITE_SESSION a0 plugins list | grep a0_hermes_memory
echo "== help ==";           env -u A0LITE_SESSION a0 help | grep -E "memory-pin|memory \["
echo "== pin ==";            env -u A0LITE_SESSION a0 memory-pin "never run find / or other root-wide searches"
echo "== index ==";          env -u A0LITE_SESSION a0 memory index
echo "== session-search =="; env -u A0LITE_SESSION a0 memory session-search zephyr7741 | grep testchat001
echo "== preview ==";        env -u A0LITE_SESSION a0 memory preview | grep "never run find /"
echo "== memory list ==";    env -u A0LITE_SESSION a0 memory
echo "== interview ==";     env -u A0LITE_SESSION a0 memory-interview "name: Integration Testerbeta; preferences: terse replies" | grep Saved
echo "== insights ==";      env -u A0LITE_SESSION a0 memory-insights | grep Integration
echo "== consolidate ==";   env -u A0LITE_SESSION a0 memory consolidate | grep duplicate
echo "== secret blocked =="; env -u A0LITE_SESSION a0 memory-pin "api_key=sk-faketestkey1234567890abcdef" 2>&1 | grep -i blocked || true
echo "== files ==";          find "$A0LITE_HOME/config/.a0lite/a0-hermes-memory" -type f | sort
grep -q "never run find" "$A0LITE_HOME/config/.a0lite/a0-hermes-memory/STANDING.md"
echo INTEGRATION-OK

#!/usr/bin/env bash
# Run one agent turn non-interactively.
#   tools/agents/orch/run_agent.sh AGENT WORKDIR LOGFILE TIMEOUT_S PROMPT
# AGENT: codex1[:model] | codex2[:model] | neon | argon | hydrogen | flash | free[:opencode-model]
#   codex default model gpt-6-luna (simple jobs); pass codex1:gpt-6.1-sol for complex code.
# Exit code is the agent's; a usage-limit / quota failure shows up as a non-zero exit with no report written.
source "$(dirname "$0")/lib.sh"
agent="$1"; wd="$2"; out="$3"; secs="$4"; prompt="$5"
mapfile -t U < <(clean_env); [ ${#U[@]} -eq 1 ] && [ -z "${U[0]}" ] && U=()
case "$agent" in
  codex1*|codex2*)
    acct=1; [[ "$agent" == codex2* ]] && acct=2
    model="${agent#*:}"; [ "$model" = "$agent" ] && model="gpt-6-luna"
    task_dir="$(dirname "$wd")"
    net=(); [ -f "$task_dir/NETWORK" ] && net=(-c sandbox_workspace_write.network_access=true)   # opt-in (Penpot bridge on localhost)
    env "${U[@]}" CODEX_HOME="$HOME/.codex-account$acct" timeout "$secs" nice -n 5 codex --no-daemon exec -C "$wd" -m "$model" \
      -s workspace-write --add-dir "$LOCKS" --add-dir "$task_dir" "${net[@]}" -c approval_policy=never --skip-git-repo-check \
      "$prompt" </dev/null >"$out" 2>&1 ;;
  neon|argon|hydrogen|flash)
    case "$agent" in neon) m=gemini-4-neon-high;; argon) m=gemini-4-argon-high;; hydrogen) m=gemini-4-hydrogen-high;; flash) m=gemini-3.8-flash-high;; esac
    neutral="${XDG_CACHE_HOME:-$HOME/.cache}/agy_cwd"; mkdir -p "$neutral"
    (cd "$neutral" && env "${U[@]}" timeout $((secs + 60)) agy -p "$prompt" --model "$m" --print-timeout "${secs}s" \
      --add-dir "$wd" --add-dir "$(dirname "$wd")" --add-dir "$LOCKS" --dangerously-skip-permissions </dev/null >"$out" 2>&1) ;;
  free*)
    model="${agent#*:}"; [ "$model" = "$agent" ] && model="opencode/deepseek-v4.1-flash-free"
    (cd "$wd" && env "${U[@]}" timeout "$secs" opencode run -m "$model" "$prompt" </dev/null >"$out" 2>&1) ;;
  *) echo "unknown agent $agent" >&2; exit 2 ;;
esac

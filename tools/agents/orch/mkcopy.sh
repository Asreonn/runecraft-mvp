#!/usr/bin/env bash
# Create work/<task>/repo (the agent's copy) and repo_base (untouched base) from the CURRENT main tree.
#   tools/agents/orch/mkcopy.sh TASK
# Skips heavy/derived folders; keeps production/ui_design + production/specs and the visual baseline fixture.
source "$(dirname "$0")/lib.sh"
task="${1:?TASK}"; dir="$ROOT/work/$task"
mkdir -p "$dir"
if [ -d "$dir/repo" ] && [ -d "$dir/repo_base" ]; then log "mkcopy $task: copy exists, kept"; exit 0; fi
rm -rf "$dir/repo" "$dir/repo_base"
filters=(--exclude=/.godot --exclude=/work --exclude=/_build
  --include=/production/ --include=/production/ui_design/*** --include=/production/specs/*** --exclude=/production/*
  --include=/tests/artifacts/ --include=/tests/artifacts/visual_v1/ --include=/tests/artifacts/visual_v1/baseline/***
  --exclude=/tests/artifacts/** --exclude=__pycache__
  --exclude=/tools/audio_factory/library --exclude=/tools/audio_factory/.venv --exclude=/tools/audio_factory/renders --exclude=/tools/audio_factory/runtime)
rsync -a "${filters[@]}" "$ROOT/" "$dir/repo_base/"
rsync -a "$dir/repo_base/" "$dir/repo/"
date +%F_%T > "$dir/BASE_TIME"
log "mkcopy $task: $(du -sh "$dir/repo" | cut -f1)"

#!/bin/bash
# BANYAN STARTUP HOOK — Prompt checkin on session start
#
# Claude Code "SessionStart" hook. Fires when a new session begins.
# Blocks and tells the AI to call banyan_checkin with session_start:true
# so the response includes the agent's persistent diary entries on this
# trunk (the Memento polaroid wall) — not just the single-string handoff
# from the previous session.
#
# Only in a repo that uses Banyan (banyan-opt-in.sh). In a repo that hasn't
# decided, it asks the user once and records the answer; in a disabled repo
# it does nothing.

INPUT=$(cat)
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$HOOK_DIR/banyan-opt-in.sh"
banyan_repo_state "$INPUT"

case "$BANYAN_STATE" in
    disabled)
        echo "{}"
        exit 0
        ;;
    undecided)
        banyan_block "This repo ($BANYAN_ROOT) hasn't chosen whether to use Banyan check-ins. Ask the user once, before other work: 'Use Banyan check-ins in this repo (orientation at session start, periodic diary checkpoints, a save before compaction)?' If yes: run  bash '$HOOK_DIR/banyan-repo.sh' enable '$BANYAN_ROOT'  (add --trunk <trunk_id> if they name the trunk), then call banyan_checkin with session_start:true. If no: run  bash '$HOOK_DIR/banyan-repo.sh' disable '$BANYAN_ROOT'  and don't use Banyan here. The answer is remembered for this repo, so never ask again."
        exit 0
        ;;
esac

banyan_block "New session. Call banyan_checkin with your agent_id (and optionally role + trunk_id) AND session_start:true to orient. The response includes: what changed since your last session, the previous session's handoff string, AND your diary entries on this trunk (last 20 — the persistent Memento polaroid wall for your (user, agent_id, trunk_id) cell, surviving across sessions). If you don't yet know which trunk you're on, run banyan_list_trunks first. Example: banyan_checkin({ agent_id: 'code-builder', role: 'code-builder', trunk_id: '<your-trunk-id>', session_start: true })"

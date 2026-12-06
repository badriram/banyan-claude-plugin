#!/bin/bash
# BANYAN OPT-IN — sourced by every Banyan hook.
#
# Banyan check-ins are per repo, and the user decides once per repo:
#   - enabled:   the hooks prompt as usual (start, periodic diary, pre-compact);
#   - disabled:  every hook prints "{}" and stays silent;
#   - undecided: the SessionStart hook asks the user once whether to use
#                Banyan here, and the answer is recorded; the other hooks
#                stay silent until then.
#
# The decision is the user's, kept in ~/.banyan/repos.json keyed by the repo
# root (git top level, else the working directory); banyan-repo.sh writes it.
# A repo can also opt itself in for everyone with a committed
# .claude/banyan.json, which may name its trunk:
#   { "trunk_id": "bnyn-…", "agent_id": "code-builder", "role": "code-builder" }
# A user's "disabled" overrides that file.
#
# banyan_repo_state INPUT_JSON
#   Sets BANYAN_ROOT, BANYAN_STATE (enabled | disabled | undecided) and
#   BANYAN_HINT (one sentence naming the repo's trunk/agent_id/role, or "").
banyan_repo_state() {
    local cwd
    cwd=$(printf '%s' "$1" | python3 -c "import sys,json
try: print(json.load(sys.stdin).get('cwd') or '')
except Exception: print('')" 2>/dev/null)
    cwd="${cwd:-$PWD}"
    BANYAN_ROOT=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null || echo "$cwd")
    eval "$(python3 - "$BANYAN_ROOT" "$HOME/.banyan/repos.json" <<'PYEOF' 2>/dev/null
import json, os, shlex, sys
root, store = sys.argv[1], sys.argv[2]
try:
    rec = json.load(open(store)).get(root, {})
except Exception:
    rec = {}
cfg = {}
p = os.path.join(root, ".claude", "banyan.json")
if os.path.isfile(p):
    try:
        cfg = json.load(open(p)) or {}
    except Exception:
        cfg = {}
    cfg["_file"] = True
state = rec.get("state")
if state not in ("enabled", "disabled"):
    state = "enabled" if cfg.get("_file") else "undecided"
merged = {k: rec.get(k) or cfg.get(k) for k in ("trunk_id", "agent_id", "role")}
parts = ["%s '%s'" % (k, v) for k, v in merged.items() if v]
hint = ("This repo's Banyan settings: " + ", ".join(parts) + ".") if parts else ""
print("BANYAN_STATE=%s" % shlex.quote(state))
print("BANYAN_HINT=%s" % shlex.quote(hint))
PYEOF
)"
    BANYAN_STATE="${BANYAN_STATE:-undecided}"
}

# banyan_block REASON — prints a block decision, with BANYAN_HINT appended,
# as safely quoted JSON.
banyan_block() {
    python3 -c 'import json,sys; print(json.dumps({"decision":"block","reason": (sys.argv[1]+" "+sys.argv[2]).strip()}))' "$1" "$BANYAN_HINT"
}

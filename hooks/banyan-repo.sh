#!/bin/bash
# banyan-repo.sh — record the user's choice to use Banyan check-ins in a repo.
#
#   banyan-repo.sh enable  [DIR] [--trunk ID] [--agent ID] [--role ROLE]
#   banyan-repo.sh disable [DIR]
#   banyan-repo.sh status  [DIR]
#
# DIR defaults to the working directory; the record is keyed by its git top
# level. Stored in ~/.banyan/repos.json. Run it only on the user's answer.
set -euo pipefail
cmd="${1:-status}"; shift || true
dir="$PWD"
if [ $# -gt 0 ] && [ "${1#--}" = "$1" ]; then dir="$1"; shift; fi
root=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null || (cd "$dir" && pwd))
mkdir -p "$HOME/.banyan"
python3 - "$cmd" "$root" "$HOME/.banyan/repos.json" "$@" <<'PYEOF'
import json, os, sys, tempfile
cmd, root, store, rest = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:]
try:
    data = json.load(open(store))
except Exception:
    data = {}
if cmd == "status":
    print(json.dumps({root: data.get(root, {"state": "undecided"})}))
    sys.exit(0)
if cmd not in ("enable", "disable"):
    sys.exit("usage: banyan-repo.sh enable|disable|status [DIR] [--trunk ID] [--agent ID] [--role ROLE]")
rec = {"state": "enabled" if cmd == "enable" else "disabled"}
flags = {"--trunk": "trunk_id", "--agent": "agent_id", "--role": "role"}
i = 0
while i < len(rest):
    if rest[i] in flags and i + 1 < len(rest) and cmd == "enable":
        rec[flags[rest[i]]] = rest[i + 1]
        i += 2
    else:
        sys.exit("unknown argument: %s" % rest[i])
data[root] = rec
fd, tmp = tempfile.mkstemp(dir=os.path.dirname(store))
with os.fdopen(fd, "w") as f:
    json.dump(data, f, indent=2, sort_keys=True)
os.replace(tmp, store)
print("%s: Banyan check-ins %s" % (root, rec["state"]))
PYEOF

#!/usr/bin/env bash
# Doctor probes for winter-codeberg — diagnose tea CLI prerequisites for /wc-issue.
# Contract: workspace:/ai/winter-cli/setup.md#extension-doctor-probes
set -u

emit() {
  python3 -c '
import json, sys
o = {"name": sys.argv[1], "status": sys.argv[2]}
if sys.argv[3]: o["message"] = sys.argv[3]
if sys.argv[4]: o["remediation"] = sys.argv[4]
print(json.dumps(o))
' "$1" "$2" "${3:-}" "${4:-}"
}

strip_ansi() { sed -E 's/\x1b\[[0-9;]*[a-zA-Z]//g' <<<"${1:-}"; }
first_line() { printf '%s' "${1:-}" | head -n1; }

# Probe 1: tea binary present.
if tea_version=$(tea --version 2>/dev/null); then
  tea_present=1
  emit "tea binary" "pass" "$(first_line "$(strip_ansi "$tea_version")")"
else
  tea_present=0
  emit "tea binary" "fail" "tea CLI not found on PATH" \
       "Install tea: https://gitea.com/gitea/tea#installation"
fi

# Probe 2: tea codeberg login — skip when the binary probe already failed.
# `tea login list --output yaml` uses capitalised keys (Name/URL) with single-quoted values.
if (( tea_present )); then
  if logins=$(tea login list --output yaml 2>/dev/null) && {
       grep -Eiq "^[[:space:]]*name:[[:space:]]*'?codeberg'?[[:space:]]*$" <<<"$logins" ||
       grep -Eiq "^[[:space:]]*url:[[:space:]]*'?https://codeberg\.org/?'?[[:space:]]*$" <<<"$logins"
     }; then
    emit "tea codeberg login" "pass"
  else
    emit "tea codeberg login" "fail" "no tea login entry for codeberg" \
         "Run \`tea login add --name codeberg --url https://codeberg.org --token <token>\` (see ai/tea-cli.md)."
  fi
fi

# Probe 3: codeberg.org reachable — 5s timeout; warn on network error.
# Use GET (discarding body) since the API rejects HEAD with 405.
if err=$(curl -fsS --max-time 5 -o /dev/null https://codeberg.org/api/v1/version 2>&1); then
  emit "codeberg.org reachable" "pass"
else
  emit "codeberg.org reachable" "warn" "$(first_line "${err:-curl failed}")"
fi

exit 0

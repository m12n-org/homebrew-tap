#!/usr/bin/env bash
# Keeps this tap on the install script DexCode serves.
#
#   tools/update.sh --check   exits 1 when the served script is not the one in this repository
#   tools/update.sh           takes the served script in two commits: the file, then the formula that names that commit
#
# It pushes nothing. Read the script's change, then push both commits together.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

script=bootstrap/install.sh
formula=Formula/dex-setup.rb
origin=https://dexcode.ai

sha256() { python3 -I -c 'import hashlib, sys; print(hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest())' "$1"; }

served=$(mktemp)
trap 'rm -f "$served"' EXIT
curl -fsSL --proto '=https' --retry 3 -o "$served" "$origin/install.sh"
stated=$(curl -fsSL --proto '=https' --retry 3 "$origin/install.sha256")
got=$(sha256 "$served")
if [[ "$got" != "$stated" ]]; then
  echo "The served script's SHA-256 is $got, and $origin/install.sha256 says $stated. Nothing was changed." >&2
  exit 1
fi

held=$(sha256 "$script")
named=$(sed -n 's/^  sha256 "\([0-9a-f]\{64\}\)"$/\1/p' "$formula")
if [[ "${1:-}" == --check ]]; then
  if [[ "$held" != "$named" ]]; then
    echo "$formula names $named, and $script is $held." >&2
    exit 1
  fi
  if [[ "$held" != "$got" ]]; then
    echo "DexCode serves another install script now ($got). Run tools/update.sh, read the change and push it." >&2
    exit 1
  fi
  echo "The tap holds the script DexCode serves: $got"
  exit 0
fi

if [[ "$held" == "$got" && "$named" == "$got" ]]; then
  echo "Nothing to do: the tap holds the script DexCode serves."
  exit 0
fi
if [[ -n "$(git status --porcelain)" ]]; then
  echo "Commit or remove your changes first." >&2
  exit 1
fi
version=$(sed -n 's/^BOOTSTRAP_VERSION=\([0-9][0-9.]*\)$/\1/p' "$served")
if [[ ! "$version" =~ ^[0-9]+(\.[0-9]+)+$ ]]; then
  echo "The served script names no version. Nothing was changed." >&2
  exit 1
fi

if [[ "$held" != "$got" ]]; then
  cat "$served" > "$script"
  git add "$script"
  git commit -qm "chore(bootstrap): take the served install script $version"
fi
commit=$(git log -1 --format=%H -- "$script")
before=$(sed -n 's/^  version "\(.*\)"$/\1/p' "$formula")
TAP_FORMULA=$formula TAP_COMMIT=$commit TAP_VERSION=$version TAP_SHA=$got python3 -I - <<'PY'
import os, re
from pathlib import Path

path = Path(os.environ["TAP_FORMULA"])
text = path.read_text()
old = re.search(r'^  version "(.*)"$', text, re.M).group(1)
for pattern, value in (
    (r'(homebrew-tap/)[0-9a-f]{40}(/bootstrap/install\.sh")', os.environ["TAP_COMMIT"]),
    (r'(^  version ").*(")$', os.environ["TAP_VERSION"]),
    (r'(^  sha256 ")[0-9a-f]{64}(")$', os.environ["TAP_SHA"]),
):
    text, count = re.subn(pattern, lambda m: m.group(1) + value + m.group(2), text, flags=re.M)
    if count != 1:
        raise SystemExit(f"{path}: expected one line for {pattern}, found {count}")
# The same version with other bytes (new release keys, for one) reaches people who have it only by a new revision.
revision = re.search(r"^  revision (\d+)\n", text, re.M)
text = re.sub(r"^  revision \d+\n", "", text, flags=re.M)
if old == os.environ["TAP_VERSION"]:
    number = int(revision.group(1)) + 1 if revision else 1
    text = re.sub(r"(^  license .*\n)", lambda m: m.group(1) + f"  revision {number}\n", text, flags=re.M)
path.write_text(text)
PY
git add "$formula"
git commit -qm "feat(dex-setup): install script $version"
echo "dex-setup $before to $version, in the last commits. Read the script's change (git show $commit), then push."

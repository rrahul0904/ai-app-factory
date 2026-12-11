#!/usr/bin/env bash
# Import an exact upstream commit, retaining all upstream Git history.
set -euo pipefail
readonly UPSTREAM=https://github.com/BuffApe/BuffApe.git
readonly PIN=db2c5ec8c0e05d6a2bb717ae0e292c7f72a89af5
readonly TARGET=refs/heads/upstream/buffape
cd "$(git rev-parse --show-toplevel)"
test -z "$(git status --porcelain)" || { echo "Refusing dirty working tree" >&2; exit 1; }
case "$(git remote get-url origin)" in
  https://github.com/rrahul0904/ai-app-factory.git|https://github.com/rrahul0904/ai-app-factory|git@github.com:rrahul0904/ai-app-factory.git) ;;
  *) echo "Unexpected origin" >&2; exit 1;;
esac
git fetch --no-tags "$UPSTREAM" "$PIN"
test "$(git rev-parse FETCH_HEAD)" = "$PIN"
existing="$(git ls-remote origin "$TARGET" | cut -f1)"
if [ -n "$existing" ] && [ "$existing" != "$PIN" ]; then
  echo "Refusing to overwrite a different upstream baseline" >&2
  exit 1
fi
git push origin "$PIN:$TARGET"
echo "Verified upstream baseline: $(git ls-remote origin "$TARGET")"

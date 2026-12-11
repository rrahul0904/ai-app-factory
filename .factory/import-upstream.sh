#!/usr/bin/env bash
# Exact-history import: requires a human-authorized Git credential with workflow permission.
# Snapshot mode: imports the complete tracked upstream tree under app/, with its upstream
# workflows preserved as inactive source files. Our own root CI is the only active workflow.
set -euo pipefail
readonly UPSTREAM=https://github.com/BuffApe/BuffApe.git
readonly PIN=db2c5ec8c0e05d6a2bb717ae0e292c7f72a89af5
cd "$(git rev-parse --show-toplevel)"
test -z "$(git status --porcelain)" || { echo "Refusing dirty working tree" >&2; exit 1; }
case "$(git remote get-url origin)" in
  https://github.com/rrahul0904/ai-app-factory.git|https://github.com/rrahul0904/ai-app-factory|git@github.com:rrahul0904/ai-app-factory.git) ;;
  *) echo "Unexpected origin" >&2; exit 1;;
esac
git fetch --no-tags "$UPSTREAM" "$PIN"
test "$(git rev-parse FETCH_HEAD)" = "$PIN"
case "${1:---history}" in
  --history)
    target=refs/heads/upstream/buffape
    existing="$(git ls-remote origin "$target" | cut -f1)"
    if [ -n "$existing" ] && [ "$existing" != "$PIN" ]; then
      echo "Refusing to overwrite a different upstream baseline" >&2; exit 1
    fi
    git push origin "$PIN:$target"
    test "$(git ls-remote origin "$target" | cut -f1)" = "$PIN"
    ;;
  --snapshot)
    test "$(git branch --show-current)" = main
    git fetch origin main
    test "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" || { echo "Main moved; refusing import" >&2; exit 1; }
    expected="$(git rev-parse "$PIN^{tree}")"
    if git cat-file -e HEAD:app 2>/dev/null; then
      test "$(git rev-parse HEAD:app)" = "$expected" || { echo "Existing app has diverged; refusing overwrite" >&2; exit 1; }
    else
      git read-tree --prefix=app/ "$PIN^{tree}"
      test "$(git write-tree | xargs -I{} git rev-parse '{}:app')" = "$expected"
      git -c user.name='AI App Factory CI' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' commit -m "Import complete BuffApe source snapshot at $PIN"
      git push origin HEAD:refs/heads/main
    fi
    git fetch origin main
    test "$(git rev-parse origin/main:app)" = "$expected"
    printf 'Verified full source tree %s at upstream commit %s\n' "$expected" "$PIN"
    ;;
  *) echo "Usage: $0 [--history|--snapshot]" >&2; exit 2;;
esac

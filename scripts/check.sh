#!/usr/bin/env bash
# Local-only checks. No sync, install, network, commit or publish steps.
set -u
if [ "$#" -ne 0 ]; then
    echo '用法：bash scripts/check.sh' >&2
    exit 2
fi
cd -- "$(dirname "$0")/.." || exit 2
command -v python3 >/dev/null && command -v git >/dev/null || exit 2
git --no-optional-locks rev-parse --is-inside-work-tree >/dev/null || exit 2

failed=0
git --no-optional-locks diff --check || failed=1
git --no-optional-locks diff --cached --check || failed=1
python3 -B -m unittest tests.test_sync_johnshall_adblock \
    tests.test_gmoogway_complement tests.test_build_adblock_only_module || failed=1
if ! python3 -B scripts/build_adblock_only_module.py --check; then
    echo "组合模块一致性未通过。未改写产物，重建和发布须分别核对授权。" >&2
    failed=1
fi
exit "$failed"

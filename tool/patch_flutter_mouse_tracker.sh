#!/usr/bin/env bash
# Apply the upstream fix for Flutter issue #195780:
# MouseTracker._deviceUpdatePhase did not reset its debug guard when a
# hit-test/hover callback threw, so one error froze all future mouse input and
# spammed "'!_debugDuringDeviceUpdate': is not true".
#
# The patch is safe to re-run (idempotent) and only affects debug assertions.
# Revert with: git -C "$FLUTTER_ROOT" checkout -- \
#   packages/flutter/lib/src/rendering/mouse_tracker.dart
set -euo pipefail

FLUTTER_BIN="$(readlink -f "$(command -v flutter)")"
FLUTTER_ROOT="$(cd "$(dirname "$FLUTTER_BIN")/.." && pwd)"
TARGET="$FLUTTER_ROOT/packages/flutter/lib/src/rendering/mouse_tracker.dart"

if [[ ! -f "$TARGET" ]]; then
  echo "Flutter SDK not found at: $FLUTTER_ROOT" >&2
  exit 1
fi

python3 - "$TARGET" <<'PY'
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
source = path.read_text()

old = """    assert(() {
      _debugDuringDeviceUpdate = true;
      return true;
    }());
    task();
    assert(() {
      _debugDuringDeviceUpdate = false;
      return true;
    }());
"""

new = """    assert(() {
      _debugDuringDeviceUpdate = true;
      return true;
    }());
    try {
      task();
    } finally {
      assert(() {
        _debugDuringDeviceUpdate = false;
        return true;
      }());
    }
"""

if new in source:
    print(f"Already patched: {path}")
    sys.exit(0)

if old not in source:
    print(
        "Could not find the expected MouseTracker code. The Flutter SDK may "
        "have changed; check upstream issue flutter/flutter#195780.",
        file=sys.stderr,
    )
    sys.exit(1)

path.write_text(source.replace(old, new, 1))
print(f"Patched: {path}")
PY

echo "Restart the app (or hot restart) for the framework change to take effect."

from __future__ import annotations

import importlib
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
PKG_NAME = HERE.name


sys.path.insert(0, str(HERE.parent))

MODULES = [
    f"{PKG_NAME}.params",
    f"{PKG_NAME}.mesh",
    f"{PKG_NAME}.decomposition",
    f"{PKG_NAME}.pou",
    f"{PKG_NAME}.local_operators",
    f"{PKG_NAME}.augmented_local_evp",
    f"{PKG_NAME}.coarse_space",
    f"{PKG_NAME}.preconditioner",
    f"{PKG_NAME}.offline_setup",
    f"{PKG_NAME}.solve_twolevel",
]


def main() -> int:
    print("=" * 60)
    print("[check_package] checking imports")
    print("=" * 60)

    failed = False

    for mod in MODULES:
        try:
            importlib.import_module(mod)
            print(f"[OK] {mod}")
        except Exception as e:
            failed = True
            print(f"[FAIL] {mod}: {type(e).__name__}: {e}")

    print("=" * 60)

    if failed:
        print("[check_package] ❌ some imports failed")
        return 1

    print("[check_package] ✅ all modules import successfully")
    return 0


if __name__ == "__main__":
    sys.exit(main())

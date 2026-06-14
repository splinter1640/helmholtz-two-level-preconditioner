from __future__ import annotations

if __package__:
    from .offline_setup import build_and_save_preconditioner_data
else:
    import sys
    from pathlib import Path

    HERE = Path(__file__).resolve().parent
    sys.path.insert(0, str(HERE.parent))
    from scripts.offline_setup import build_and_save_preconditioner_data


def main() -> int:
    build_and_save_preconditioner_data()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

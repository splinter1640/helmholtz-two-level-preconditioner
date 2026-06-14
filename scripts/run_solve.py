from __future__ import annotations

if __package__:
    from .solve_twolevel import solve
else:
    import sys
    from pathlib import Path

    HERE = Path(__file__).resolve().parent
    sys.path.insert(0, str(HERE.parent))
    from scripts.solve_twolevel import solve


def main() -> int:
    return int(solve())


if __name__ == "__main__":
    raise SystemExit(main())

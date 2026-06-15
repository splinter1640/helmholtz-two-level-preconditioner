from __future__ import annotations

from pathlib import Path
import os
import numpy as np
from petsc4py import PETSc

from .params import PARAMS
from .mesh import build_system
from .preconditioner import build_two_level_preconditioner, apply_hybrid_preconditioner
from .coarse_space import deserialize_E0
from .solve_twolevel import (
    _load_npz_payload,
    _extract_prefixed,
    _rebuild_pou_data,
    _petsc_vec_to_numpy,
    _numpy_to_petsc_vec,
    _relative_residual,
    _write_solution,
)


def tprint(msg: str) -> None:
    if PARAMS.verbose:
        print(msg, flush=True)


def matvec_np(A: PETSc.Mat, x: np.ndarray) -> np.ndarray:
    x_p = _numpy_to_petsc_vec(x)
    y_p = PETSc.Vec().createSeq(len(x))
    y_p.setUp()
    A.mult(x_p, y_p)
    return _petsc_vec_to_numpy(y_p)


def main() -> int:
    omega = float(os.environ.get("HELMHOLTZ_RICHARDSON_OMEGA", "1.0"))
    max_it = int(os.environ.get("HELMHOLTZ_RICHARDSON_MAX_IT", "80"))
    tol = float(os.environ.get("HELMHOLTZ_RICHARDSON_RTOL", "1.0e-6"))
    history_path = Path(os.environ.get("HELMHOLTZ_RICHARDSON_HISTORY", PARAMS.gmres_history_path.replace("gmres", "richardson")))

    tprint("=" * 72)
    tprint("[richardson] diagnostic preconditioned Richardson iteration")
    tprint("=" * 72)
    tprint(f"[richardson] omega       = {omega:.6e}")
    tprint(f"[richardson] max_it      = {max_it}")
    tprint(f"[richardson] rtol        = {tol:.6e}")
    tprint(f"[richardson] precond NPZ = {PARAMS.preconditioner_npz_path}")

    payload = _load_npz_payload(PARAMS.preconditioner_npz_path)
    N_saved = int(np.asarray(payload["N_global"]).reshape(-1)[0])

    decomp_payload = _extract_prefixed(payload, "decomp")
    pou_payload = _extract_prefixed(payload, "pou")
    local_ops_payload = _extract_prefixed(payload, "local_ops")
    coarse_payload = _extract_prefixed(payload, "coarse")

    pou_data = _rebuild_pou_data(pou_payload)
    E0 = deserialize_E0(coarse_payload)

    mesh, facet_tags, cell_tags, V, Acoef, Vcoef, beta, A_global, b_global = build_system()
    N_now = int(V.dofmap.index_map.size_local)

    if N_saved != N_now:
        raise RuntimeError(f"Offline/online mismatch: saved N={N_saved}, current N={N_now}")

    tprint(f"[richardson] N_saved    = {N_saved}")
    tprint(f"[richardson] E0_loaded  = {E0.shape}")

    precond = build_two_level_preconditioner(
        A_global=A_global,
        decomposition=decomp_payload,
        pou_data=pou_data,
        E0=E0,
        local_patch_ops_payload=local_ops_payload,
    )

    b = _petsc_vec_to_numpy(b_global)
    b_norm = float(np.linalg.norm(b))
    x = np.zeros(N_now, dtype=np.complex128)

    history = []
    reason = -1

    for it in range(max_it + 1):
        relres = _relative_residual(A_global, x, b)
        history.append(relres)
        tprint(f"[richardson] iter={it:04d} true_relres={relres:.6e}")

        if relres <= tol:
            reason = 2
            break

        if it == max_it:
            break

        r = b - matvec_np(A_global, x)
        z = apply_hybrid_preconditioner(precond=precond, A_global=A_global, x=r)
        x = x + omega * z

    history_path.parent.mkdir(parents=True, exist_ok=True)
    with open(history_path, "w") as f:
        for i, r in enumerate(history):
            f.write(f"{i} {r:.16e}\n")

    tprint("=" * 72)
    tprint("[richardson] finished")
    tprint(f"[richardson] reason      = {reason}")
    tprint(f"[richardson] iterations  = {len(history)-1}")
    tprint(f"[richardson] residual    = {history[-1]:.6e}")
    tprint(f"[richardson] history     = {history_path}")
    tprint("=" * 72)

    if PARAMS.write_solution:
        _write_solution(mesh, V, x)

    return 0 if reason == 2 else 1


if __name__ == "__main__":
    raise SystemExit(main())

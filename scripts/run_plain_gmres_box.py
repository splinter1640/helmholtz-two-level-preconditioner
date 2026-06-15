#!/usr/bin/env python3
from pathlib import Path
import os
import sys
import time
import numpy as np
from scipy.sparse import linalg as spla

REPO_ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO_ROOT))

from scripts.mesh import build_system


def petsc_vec_to_numpy(v):
    return np.asarray(v.array, dtype=np.complex128).copy()


def true_relative_residual(A, x, b):
    xp = A.createVecRight()
    yp = A.createVecLeft()
    xp.array[:] = np.asarray(x, dtype=np.complex128)
    A.mult(xp, yp)
    r = b - petsc_vec_to_numpy(yp)
    return np.linalg.norm(r) / np.linalg.norm(b)


if len(sys.argv) != 6:
    raise SystemExit(
        "usage: run_plain_gmres_box.py <case_dir> <summary_csv> <frequency_hz> <h> <mesh_path>"
    )

case_dir = Path(sys.argv[1])
summary_csv = Path(sys.argv[2])
frequency_hz = float(sys.argv[3])
hval = sys.argv[4]
mesh_path = sys.argv[5]

out_dir = case_dir / "outputs"
log_dir = case_dir / "logs"
out_dir.mkdir(parents=True, exist_ok=True)
log_dir.mkdir(parents=True, exist_ok=True)

rtol = float(os.getenv("BASELINE_GMRES_RTOL", "1e-6"))
atol = float(os.getenv("BASELINE_GMRES_ATOL", "0.0"))
restart = int(os.getenv("BASELINE_GMRES_RESTART", "100"))
maxit = int(os.getenv("BASELINE_GMRES_MAXIT", "300"))
write_xdmf = os.getenv("BASELINE_WRITE_XDMF", "1") == "1"

print("=" * 72, flush=True)
print("[baseline] Plain unpreconditioned GMRES solve", flush=True)
print("=" * 72, flush=True)
print(f"[baseline] mesh      = {mesh_path}", flush=True)
print(f"[baseline] frequency = {frequency_hz:g} Hz", flush=True)
print(f"[baseline] h         = {hval}", flush=True)
print(f"[baseline] rtol      = {rtol}", flush=True)
print(f"[baseline] restart   = {restart}", flush=True)
print(f"[baseline] maxit     = {maxit}", flush=True)

mesh, facet_tags, cell_tags, V, Acoef, Vcoef, beta, A_global, b_global = build_system()

N = int(A_global.getSize()[0])
b = petsc_vec_to_numpy(b_global)

print(f"[baseline] N         = {N}", flush=True)
print(f"[baseline] ||b||_2   = {np.linalg.norm(b):.6e}", flush=True)
print(f"[baseline] max|b|    = {np.max(np.abs(b)):.6e}", flush=True)

x_p = A_global.createVecRight()
y_p = A_global.createVecLeft()

def matvec(x):
    x_p.array[:] = np.asarray(x, dtype=np.complex128)
    A_global.mult(x_p, y_p)
    return petsc_vec_to_numpy(y_p)

A_lin = spla.LinearOperator((N, N), matvec=matvec, dtype=np.complex128)

history = []

t0 = time.time()
x, info = spla.gmres(
    A_lin,
    b,
    x0=np.zeros(N, dtype=np.complex128),
    restart=restart,
    maxiter=maxit,
    rtol=rtol,
    atol=atol,
    callback=lambda rk: history.append(float(rk)),
    callback_type="pr_norm",
)
wall = time.time() - t0

relres = true_relative_residual(A_global, x, b)
iterations = len(history)

np.save(out_dir / "solution.npy", np.asarray(x, dtype=np.complex128))

with open(out_dir / "gmres_history.txt", "w") as f:
    for r in history:
        f.write(f"{r:.16e}\n")

if write_xdmf:
    try:
        from dolfinx import fem, io
        uh = fem.Function(V, name="u_h")
        uh.x.array[:] = np.asarray(x, dtype=uh.x.array.dtype)
        with io.XDMFFile(mesh.comm, str(out_dir / "solution.xdmf"), "w") as xdmf:
            xdmf.write_mesh(mesh)
            xdmf.write_function(uh)
    except Exception as e:
        print(f"[baseline] WARNING: failed to write XDMF: {type(e).__name__}: {e}", flush=True)

print("=" * 72, flush=True)
print("[baseline] finished", flush=True)
print(f"[baseline] info       = {info}", flush=True)
print(f"[baseline] iterations = {iterations}", flush=True)
print(f"[baseline] residual   = {relres:.6e}", flush=True)
print(f"[baseline] wall_sec   = {wall:.2f}", flush=True)
print("=" * 72, flush=True)

with open(summary_csv, "a") as f:
    f.write(
        f"{frequency_hz:g},{hval},{N},{iterations},{info},"
        f"{relres:.16e},{wall:.2f},{mesh_path},{case_dir}\n"
    )

#!/usr/bin/env python
from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
import matplotlib.pyplot as plt
from scipy import sparse as sps
from scipy.sparse import linalg as spsla


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Plot raw local augmented EVP eigenvalues for one patch from saved preconditioner_data.npz."
    )
    parser.add_argument("--npz", required=True, help="Path to preconditioner_data.npz")
    parser.add_argument("--patch", type=int, default=0, help="Patch index")
    parser.add_argument("--nev", type=int, default=160, help="Number of raw eigenvalues to compute")
    parser.add_argument("--out", required=True, help="Output PNG path")
    parser.add_argument("--tol", type=float, default=1e-8)
    parser.add_argument("--maxiter", type=int, default=1000)
    parser.add_argument("--reg", type=float, default=1e-10)
    args = parser.parse_args()

    npz_path = Path(args.npz)
    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    Path("results/tables").mkdir(parents=True, exist_ok=True)

    data = np.load(npz_path, allow_pickle=True)
    patch = int(args.patch)

    rho = float(np.asarray(data["rho"]).reshape(-1)[0])
    rho2 = rho**2

    def obj(name: str):
        return data[name][patch]

    def csr(prefix: str, shape: tuple[int, int]) -> sps.csr_matrix:
        return sps.csr_matrix(
            (
                np.asarray(obj(prefix + "_data"), dtype=np.complex128),
                np.asarray(obj(prefix + "_indices"), dtype=np.int32),
                np.asarray(obj(prefix + "_indptr"), dtype=np.int32),
            ),
            shape=shape,
        )

    n_star = int(np.asarray(data["local_ops__n_star"])[patch])
    n_int = int(np.asarray(data["local_ops__n_int"])[patch])

    A = csr("local_ops__A_star", (n_star, n_star))
    Ak = csr("local_ops__A_star_k", (n_star, n_star))
    B = csr("local_ops__B_star_imp", (n_star, n_star))

    C = sps.csr_matrix(
        (
            np.asarray(obj("local_ops__C_data"), dtype=np.complex128),
            np.asarray(obj("local_ops__C_indices"), dtype=np.int32),
            np.asarray(obj("local_ops__C_indptr"), dtype=np.int32),
        ),
        shape=(n_int, n_star),
    )

    # Same PoU weighting as the offline augmented EVP.
    dofs_star = np.asarray(data["local_ops__dofs_star"][patch], dtype=np.int32)
    chi_full = np.asarray(data["pou__chi_full"][patch], dtype=float)
    chi = chi_full[dofs_star]
    Chi = sps.diags(chi.astype(np.complex128), format="csr")
    Ak = (Chi.getH() @ Ak @ Chi).tocsr()

    z_nm = sps.csr_matrix((n_star, n_int), dtype=np.complex128)
    z_mn = sps.csr_matrix((n_int, n_star), dtype=np.complex128)
    z_mm = sps.csr_matrix((n_int, n_int), dtype=np.complex128)

    K_top = sps.hstack([A, B.getH() @ C.getH()], format="csr")
    K_bot = sps.hstack([C @ B, z_mm], format="csr")
    K = sps.vstack([K_top, K_bot], format="csr")

    M_top = sps.hstack([Ak, z_nm], format="csr")
    M_bot = sps.hstack([z_mn, z_mm], format="csr")
    M = sps.vstack([M_top, M_bot], format="csr")

    total_dim = K.shape[0]
    nev = min(int(args.nev), total_dim - 2)
    ncv = min(total_dim - 1, max(nev + 60, 2 * nev + 20))

    print("npz =", npz_path)
    print("patch =", patch)
    print("n_star =", n_star, "n_int =", n_int, "total_dim =", total_dim)
    print("computing raw eigenvalues: nev =", nev, "ncv =", ncv)

    Kreg = K + float(args.reg) * sps.identity(total_dim, dtype=np.complex128, format="csr")
    lu = spsla.splu(Kreg.tocsc())

    def mv(x):
        return lu.solve(M @ x)

    T = spsla.LinearOperator((total_dim, total_dim), matvec=mv, dtype=np.complex128)
    vals, _ = spsla.eigs(
        T,
        k=nev,
        which="LR",
        ncv=ncv,
        tol=float(args.tol),
        maxiter=int(args.maxiter),
    )

    vals = vals[np.isfinite(vals)]
    vals = vals[np.argsort(vals.real)[::-1]]

    re = vals.real
    im = np.abs(vals.imag)
    idx = np.arange(1, len(vals) + 1)

    csv = Path("results/tables") / f"raw_eigenvalues_{out.stem}_patch{patch:03d}.csv"
    with csv.open("w") as f:
        f.write("index,real,imag_abs\n")
        for j, v in enumerate(vals, start=1):
            f.write(f"{j},{v.real:.17e},{abs(v.imag):.17e}\n")

    plt.figure(figsize=(7.2, 4.8))
    plt.semilogy(idx, re, marker="o", markersize=3, linewidth=1.2, label=f"patch {patch}")
    plt.axhline(rho2, color="black", linestyle="--", linewidth=1.2, label=rf"$\rho^2={rho2:.2f}$")
    plt.xlabel("Raw eigenvalue index")
    plt.ylabel(r"$\operatorname{Re}(\lambda)$")
    plt.title(f"Raw local eigenvalues, patch {patch}")
    plt.grid(True, which="both", linestyle=":", linewidth=0.7)
    plt.legend()
    plt.tight_layout()
    plt.savefig(out, dpi=300)
    plt.savefig(out.with_suffix(".pdf"))

    print("min/max Re =", float(re.min()), float(re.max()))
    print("max |Im| =", float(im.max()))
    print("count Re > rho^2 =", int(np.sum(re > rho2)))
    print("wrote", csv)
    print("wrote", out)
    print("wrote", out.with_suffix(".pdf"))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

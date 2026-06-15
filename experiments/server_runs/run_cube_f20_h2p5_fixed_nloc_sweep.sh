#!/bin/bash
set -euo pipefail

cd /scratch/sahakyan/Project_paper_correct

experiment="cube_f20_paperpou_fixed_nloc_h2p5_2026_05_13"

export HELMHOLTZ_MESH_PATH="meshes/cube/cube_2026_05_08_volume_family/L200_H80_h2p5_d1_cube/volume_mesh_gbg.xdmf"
export HELMHOLTZ_FREQUENCY_HZ=20
export HELMHOLTZ_RHO=1.10
export HELMHOLTZ_N_SUBDOMAINS=16
export HELMHOLTZ_OVERLAP_LAYERS=1
export HELMHOLTZ_OVERSAMPLE_LAYERS=3
export HELMHOLTZ_PATCH_WORKERS=16

export HELMHOLTZ_LOCAL_EVP_BACKEND=arpack
export HELMHOLTZ_ARPACK_NEV_INITIAL=120
export HELMHOLTZ_ARPACK_NCV_MIN_EXTRA=60
export HELMHOLTZ_ARPACK_MAXITER=1000
export HELMHOLTZ_ARPACK_TOL=1e-8
export HELMHOLTZ_ARPACK_GROWTH=1.5
export HELMHOLTZ_ARPACK_MAX_NEV_FRAC=0.85

for nloc in 40 60 80 100; do
  export HELMHOLTZ_NMODES_PER_PATCH="$nloc"

  run_name="cube_L200_H80_h2p5_d1_f20_nloc${nloc}_M16_ol1_os3_pw16_paperpou"
  run_dir="results/structured_runs/${experiment}/${run_name}"

  if [ -f "${run_dir}/outputs/solution.npy" ]; then
    echo "[SKIP] ${run_name} already has solution.npy"
    continue
  fi

  echo "[RUN] ${run_name}"
  echo "[PARAMS] frequency=20 rho=1.10 M=16 overlap=1 oversampling=3 fixed_nloc=${nloc}"
  start=$(date +%s)
  ./experiments/run_managed_case.sh "$experiment" "$run_name"
  end=$(date +%s)
  echo "[DONE] ${run_name}"
  echo "[TOTAL_SECONDS] $((end - start))"
done

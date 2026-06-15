#!/bin/bash
set -euo pipefail

cd /scratch/sahakyan/Project_paper_correct

src_run="results/structured_runs/city_f30_paperpou_h3_M64_os1_nloc60_2026_05_23/city_realmesh_L500_H80_h3_d1_poseidon_f30_nloc60_M64_ol1_os1_pw16_paperpou"
src_npz="$src_run/data/preconditioner_data.npz"

if [ ! -f "$src_npz" ]; then
  echo "[ERROR] Missing source NPZ:"
  echo "$src_npz"
  exit 1
fi

for nloc in 20 30 40 50; do
  experiment="city_f30_paperpou_h3_M64_os1_nloc${nloc}_from60_patchwise_2026_05_25"
  case="city_realmesh_L500_H80_h3_d1_poseidon_f30_nloc${nloc}_M64_ol1_os1_pw16_paperpou_from60_patchwise"
  case_dir="results/structured_runs/$experiment/$case"
  dst_npz="$case_dir/data/preconditioner_data.npz"

  mkdir -p "$case_dir/data" "$case_dir/logs" "$case_dir/outputs" "$case_dir/meta"

  echo "=================================================="
  echo "[extract patchwise] nloc=$nloc from nloc=60"
  echo "[extract patchwise] dst=$dst_npz"
  echo "=================================================="

  python - "$src_npz" "$dst_npz" "$nloc" <<'PY'
import sys
import numpy as np
from pathlib import Path

src = Path(sys.argv[1])
dst = Path(sys.argv[2])
new_nloc = int(sys.argv[3])

M = 64
old_nloc = 60

data = np.load(src, allow_pickle=True)
out = {}

keep_cols = np.concatenate([
    np.arange(p * old_nloc, p * old_nloc + new_nloc, dtype=np.int64)
    for p in range(M)
])

print("[extract] keep columns:", keep_cols.shape)
print("[extract] first patch cols:", keep_cols[:new_nloc])
print("[extract] last patch cols:", keep_cols[-new_nloc:])

for key in data.files:
    arr = data[key]

    if key in ("coarse__E0_real", "coarse__E0_imag"):
        print(f"[extract] {key}: {arr.shape} -> ({arr.shape[0]}, {len(keep_cols)})")
        out[key] = arr[:, keep_cols]

    elif key == "local_modes__lambda_by_patch":
        reduced = np.empty(M, dtype=object)
        for p in range(M):
            reduced[p] = np.asarray(arr[p])[:new_nloc]
        out[key] = reduced
        print(f"[extract] {key}: patchwise first {new_nloc}")

    elif key == "coarse__lambda_by_patch":
        reduced = np.empty(M, dtype=object)
        for p in range(M):
            reduced[p] = np.asarray(arr[p])[:new_nloc]
        out[key] = reduced
        print(f"[extract] {key}: patchwise first {new_nloc}")

    elif key == "coarse__nloc_by_patch":
        out[key] = np.full(M, new_nloc, dtype=np.int64)
        print(f"[extract] {key}: all {new_nloc}")

    else:
        out[key] = arr

dst.parent.mkdir(parents=True, exist_ok=True)
np.savez_compressed(dst, **out)

check = np.load(dst, allow_pickle=True)
print("[check] E0 real shape:", check["coarse__E0_real"].shape)
print("[check] E0 imag shape:", check["coarse__E0_imag"].shape)
print("[check] nloc_by_patch:", np.unique(check["coarse__nloc_by_patch"]))
print("[done]", dst)
PY

  echo "=================================================="
  echo "[solve] city f=30 Hz, h=3, M=64, os=1, nloc=$nloc"
  echo "=================================================="

  export HELMHOLTZ_MESH_PATH="meshes/city/anders_2026_05_03_volume_family/L500_H80_h3_d1_poseidon/volume_mesh_gbg.xdmf"
  export HELMHOLTZ_FREQUENCY_HZ=30
  export HELMHOLTZ_RHO=1.10
  export HELMHOLTZ_N_SUBDOMAINS=64
  export HELMHOLTZ_OVERLAP_LAYERS=1
  export HELMHOLTZ_OVERSAMPLE_LAYERS=1
  export HELMHOLTZ_NMODES_PER_PATCH="$nloc"
  export HELMHOLTZ_PRECONDITIONER_NPZ="$dst_npz"
  export HELMHOLTZ_WRITE_SOLUTION=1
  export HELMHOLTZ_VERBOSE=1

  /usr/bin/time -p python -m scripts.run_solve 2>&1 | tee "$case_dir/logs/online.log"

  echo "[DONE] nloc=$nloc"
  echo "[CLEANUP] deleting reduced NPZ to save disk"
  rm -f "$dst_npz"
done

# Running on the compute server

This page gives a concrete example of how to run the solver on the DTCC/Chalmers
compute server. The commands assume that the repository has been cloned on the
server and that the `fenicsx-complex` conda environment is available.

The solver is run in two stages:

1. **Offline setup:** build the domain decomposition, solve the local spectral
   problems, and save the preconditioner data.
2. **Online solve:** load the saved preconditioner data and solve the global
   Helmholtz system with preconditioned GMRES.

Large meshes and generated result files are not included in this repository.
The mesh path must point to a mesh that exists on the server.

## 1. Prepare the workspace

```bash
cd /scratch/sahakyan

git clone git@github.com:splinter1640/helmholtz-two-level-preconditioner.git
cd helmholtz-two-level-preconditioner

conda activate fenicsx-complex
```

If the repository is already cloned, update it instead:

```bash
cd /scratch/sahakyan/helmholtz-two-level-preconditioner
git pull
conda activate fenicsx-complex
```

## 2. Example: box-domain run

This example runs a box-domain case at 10 Hz. Replace the mesh path if your mesh
is stored somewhere else.

```bash
cd /scratch/sahakyan/helmholtz-two-level-preconditioner
conda activate fenicsx-complex

case_dir="results/example_box_f10_h4"
mkdir -p "$case_dir/data" "$case_dir/outputs" "$case_dir/logs"

export HELMHOLTZ_MESH_PATH="/scratch/sahakyan/Project_paper_correct/meshes/cube/cube_2026_05_08_volume_family/L200_H80_h4_d1_cube/volume_mesh_gbg.xdmf"
export HELMHOLTZ_FREQUENCY_HZ=10
export HELMHOLTZ_RHO=1.10
export HELMHOLTZ_N_SUBDOMAINS=16
export HELMHOLTZ_OVERLAP_LAYERS=1
export HELMHOLTZ_OVERSAMPLE_LAYERS=3

export HELMHOLTZ_PRECONDITIONER_NPZ="$case_dir/data/preconditioner_data.npz"
export HELMHOLTZ_SOLUTION_NPY="$case_dir/outputs/solution.npy"
export HELMHOLTZ_SOLUTION_XDMF="$case_dir/outputs/solution.xdmf"
export HELMHOLTZ_GMRES_HISTORY="$case_dir/outputs/gmres_history.txt"

python -m scripts.run_offline 2>&1 | tee "$case_dir/logs/offline.log"
python -m scripts.run_solve 2>&1 | tee "$case_dir/logs/online.log"
```

Expected output files:

```text
results/example_box_f10_h4/data/preconditioner_data.npz
results/example_box_f10_h4/outputs/solution.npy
results/example_box_f10_h4/outputs/solution.xdmf
results/example_box_f10_h4/outputs/solution.h5
results/example_box_f10_h4/outputs/gmres_history.txt
results/example_box_f10_h4/logs/offline.log
results/example_box_f10_h4/logs/online.log
```

Open `solution.xdmf` in ParaView to inspect the real and imaginary parts of the
computed pressure amplitude.

## 3. Example: city-domain run

This example runs a small city-domain case at 5 Hz on the `h=5` city mesh.

```bash
cd /scratch/sahakyan/helmholtz-two-level-preconditioner
conda activate fenicsx-complex

case_dir="results/example_city_f5_h5"
mkdir -p "$case_dir/data" "$case_dir/outputs" "$case_dir/logs"

export HELMHOLTZ_MESH_PATH="/scratch/sahakyan/Project_paper_correct/meshes/city/anders_2026_05_03_volume_family/L500_H80_h5_d1_poseidon/volume_mesh_gbg.xdmf"
export HELMHOLTZ_FREQUENCY_HZ=5
export HELMHOLTZ_RHO=1.10
export HELMHOLTZ_N_SUBDOMAINS=16
export HELMHOLTZ_OVERLAP_LAYERS=1
export HELMHOLTZ_OVERSAMPLE_LAYERS=3

export HELMHOLTZ_PRECONDITIONER_NPZ="$case_dir/data/preconditioner_data.npz"
export HELMHOLTZ_SOLUTION_NPY="$case_dir/outputs/solution.npy"
export HELMHOLTZ_SOLUTION_XDMF="$case_dir/outputs/solution.xdmf"
export HELMHOLTZ_GMRES_HISTORY="$case_dir/outputs/gmres_history.txt"

python -m scripts.run_offline 2>&1 | tee "$case_dir/logs/offline.log"
python -m scripts.run_solve 2>&1 | tee "$case_dir/logs/online.log"
```

City runs can require much more memory and time than box runs. For larger city
cases, monitor the log files and available memory while the run is active.

## 4. Fixed number of local modes

By default, the spectral coarse space is selected using the threshold parameter
`HELMHOLTZ_RHO`. To force a fixed number of retained modes per patch, set
`HELMHOLTZ_NMODES_PER_PATCH`.

For example, to keep 50 local modes per subdomain:

```bash
export HELMHOLTZ_NMODES_PER_PATCH=50
```

Unset it to return to threshold-based selection:

```bash
unset HELMHOLTZ_NMODES_PER_PATCH
```

## 5. Plain GMRES baseline

The repository also contains a plain GMRES baseline for box meshes. It solves
the same assembled Helmholtz system without the two-level preconditioner.

```bash
cd /scratch/sahakyan/helmholtz-two-level-preconditioner
conda activate fenicsx-complex

python scripts/run_plain_gmres_box.py \
  results/plain_box_f10_h4 \
  results/plain_gmres_summary.csv \
  10 \
  4.0 \
  /scratch/sahakyan/Project_paper_correct/meshes/cube/cube_2026_05_08_volume_family/L200_H80_h4_d1_cube/volume_mesh_gbg.xdmf
```

The arguments are:

```text
1. output case directory
2. summary CSV file
3. frequency in Hz
4. mesh size label
5. mesh XDMF path
```

## 6. Archival thesis runners

The folder `experiments/server_runs/` contains selected runner scripts copied
from the thesis server workspace. They document how the reported thesis runs
were launched.

These scripts are not portable examples. Before running them, check:

- the hard-coded `/scratch/sahakyan/Project_paper_correct` paths,
- the mesh path,
- the case name and output directory,
- whether the script deletes `data/preconditioner_data.npz` after a successful
  solve to save disk space.

Use the commands above for a clean new run.


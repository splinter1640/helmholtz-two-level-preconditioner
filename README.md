# Two-level spectral Schwarz preconditioner for Helmholtz problems

This repository contains the Python implementation used in Marina Sahakyan's
master's thesis on finite element Helmholtz solvers for large-scale urban
acoustic simulations.

The code implements a two-level restricted additive Schwarz preconditioner with
a spectral coarse space. The implementation is intended as research code: it
documents the numerical experiments and solver workflow used in the thesis, but
it is not packaged as a general-purpose acoustic simulation product.

The partition-of-unity weights used by the preconditioner are constructed from
the cell partition: raw weights are built by a core-to-overlap graph-layer ramp
and then normalized pointwise over all patches covering each degree of freedom.

## Repository contents

```text
scripts/
  mesh.py                 finite element system assembly
  decomposition.py        METIS partitioning, overlap, oversampling
  pou.py                  partition-of-unity weights
  local_operators.py      local patch matrices
  augmented_local_evp.py  local spectral problems
  coarse_space.py         coarse basis construction and storage
  preconditioner.py       local RAS and coarse correction
  offline_setup.py        offline preconditioner construction
  solve_twolevel.py       online GMRES solve
  run_offline.py          command-line entry point for offline setup
  run_solve.py            command-line entry point for online solve
  run_plain_gmres_box.py  unpreconditioned GMRES baseline used for comparison
  params.py               default parameters and environment overrides

examples/
  run_box_example.sh      minimal example for a box/cube mesh
  run_city_server_case.sh template for a city run on the compute server

experiments/
  server_runs/            archival compute-server runners from the thesis

docs/
  run_on_server.md        copy-paste server run examples
  results.md              where to find result data from the thesis runs
```

Large meshes, generated solutions, preconditioner `.npz` files, and result
tables are intentionally not stored in this repository. They were produced on
the DTCC/Chalmers compute server and are referenced in `docs/results.md`.

## Tested software environment

The thesis runs used the `fenicsx-complex` conda environment on the compute
server. The recorded versions were:

```text
Python   3.11.15
NumPy    1.26.4
SciPy    1.17.1
DOLFINx  0.9.0
petsc4py 3.21.1
```

The implementation also uses `mpi4py`, `pymetis`, and PETSc/SciPy sparse linear
algebra. An example conda environment is provided in `environment.yml`, but the
exact server environment is the reference environment for the thesis results.

## Running the code

The code is configured through environment variables. The default paths are
relative to the repository root, but for real experiments the mesh and output
paths should normally be set explicitly.

Offline setup:

```bash
conda activate fenicsx-complex

export HELMHOLTZ_MESH_PATH=/path/to/volume_mesh_gbg.xdmf
export HELMHOLTZ_FREQUENCY_HZ=10
export HELMHOLTZ_N_SUBDOMAINS=16
export HELMHOLTZ_OVERLAP_LAYERS=1
export HELMHOLTZ_OVERSAMPLE_LAYERS=3
export HELMHOLTZ_RHO=1.10
export HELMHOLTZ_PRECONDITIONER_NPZ=data/preconditioner_data.npz

python -m scripts.run_offline
```

Online solve:

```bash
export HELMHOLTZ_PRECONDITIONER_NPZ=data/preconditioner_data.npz
export HELMHOLTZ_SOLUTION_NPY=outputs/solution.npy
export HELMHOLTZ_SOLUTION_XDMF=outputs/solution.xdmf
export HELMHOLTZ_GMRES_HISTORY=outputs/gmres_history.txt

python -m scripts.run_solve
```

Plain unpreconditioned GMRES baseline:

```bash
python scripts/run_plain_gmres_box.py \
  results/plain_case \
  results/plain_summary.csv \
  10 \
  4.0 \
  /path/to/volume_mesh_gbg.xdmf
```

The baseline script assembles the same finite element Helmholtz system, but
solves it with GMRES without applying the two-level preconditioner.

The `experiments/server_runs/` folder contains selected archival runners from
the thesis compute-server workspace. They are useful for reproducing the
reported server workflow, but they may contain server-specific paths and cleanup
steps. For new runs, start from `examples/` and set paths explicitly.

For a complete copy-paste server example, see `docs/run_on_server.md`.

The main run parameters can be overridden with:

```text
HELMHOLTZ_MESH_PATH
HELMHOLTZ_FREQUENCY_HZ
HELMHOLTZ_RHO
HELMHOLTZ_N_SUBDOMAINS
HELMHOLTZ_OVERLAP_LAYERS
HELMHOLTZ_OVERSAMPLE_LAYERS
HELMHOLTZ_SOURCE_LOCATION_MODE
HELMHOLTZ_SOURCE_X
HELMHOLTZ_SOURCE_Y
HELMHOLTZ_SOURCE_Z
HELMHOLTZ_PRECONDITIONER_NPZ
HELMHOLTZ_SOLUTION_NPY
HELMHOLTZ_SOLUTION_XDMF
HELMHOLTZ_GMRES_HISTORY
HELMHOLTZ_PATCH_WORKERS
HELMHOLTZ_LOCAL_EVP_BACKEND
HELMHOLTZ_NMODES_PER_PATCH
```

## Data and paths

The scripts do not require hard-coded absolute paths. In the thesis experiments,
absolute paths such as `/scratch/sahakyan/Project_paper_correct/...` were used
only on the compute server. For a new checkout, set `HELMHOLTZ_MESH_PATH` and
the output paths to locations that exist on that machine.

The city meshes used in the thesis were generated with the DTCC platform from
urban geometry data. The repository does not redistribute those meshes. If the
data are available on the server, point `HELMHOLTZ_MESH_PATH` to the relevant
`volume_mesh_gbg.xdmf` file.

## License

The code is released under the MIT License; see `LICENSE`. If institutional
licensing requirements apply, update the license text before publishing.

## Citation

If you use this code, please cite the thesis and this repository. A
`CITATION.cff` file is included as a starting point; update the DOI or URL after
the repository is published.

# Thesis results and data

The repository contains the implementation scripts, but not the large numerical
outputs used in the thesis.

The full thesis experiments were run on the DTCC/Chalmers compute server under
the project workspace:

```text
/scratch/sahakyan/Project_paper_correct
```

The main generated data were stored under:

```text
results/structured_runs/
results/tables/
results/plots/
```

Large files intentionally excluded from GitHub include:

- tetrahedral city and box meshes,
- preconditioner `.npz` files,
- solution `.npy`, `.h5`, and `.xdmf` files,
- raw solver logs,
- generated ParaView visualisation files.

For reproducing a thesis run, use the scripts in this repository with the same
mesh path and environment variables recorded in the thesis tables or terminal
logs. The paths in the thesis are server paths and should be replaced by local
paths when running on another machine.

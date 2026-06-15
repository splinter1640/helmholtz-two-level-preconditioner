# Experiment runners

This directory contains archival runner scripts copied from the compute-server
workspace used for the thesis experiments.

These scripts are included to document how the reported runs were launched.
They are not meant to be fully portable examples. Most of them assume the server
workspace

```text
/scratch/sahakyan/Project_paper_correct
```

and mesh/result paths below that directory. For a portable starting point, use
the scripts in `../examples/` instead.

Large meshes, generated preconditioner files, solutions, and solver logs are
not included in this repository. The generated result data from the thesis were
stored on the compute server, as described in `../docs/results.md`.

Some server runners delete `data/preconditioner_data.npz` after a successful
solve to save disk space. Failed runs generally keep the generated file for
inspection. This behavior is part of the original server workflow and should be
checked before rerunning the scripts.


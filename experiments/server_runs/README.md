# Server run scripts

The scripts in this folder are the selected final server runners used to launch
the thesis experiments and diagnostics. They set environment variables and call
the implementation in `../../scripts/`.

The folder intentionally excludes obsolete helper scripts and old interrupted
attempts. In particular, the old 10 Hz retained-mode sweep scripts depended on
a reducer helper that was not present in the final server snapshot, so they are
not included here.

Included groups:

- box-domain parameter and mesh studies,
- city-domain 20 Hz and 30 Hz feasibility runs,
- plain GMRES baseline runs,
- Richardson diagnostic run,
- local eigenvalue plotting utility.

Before rerunning any script, check the hard-coded mesh paths, case names, and
cleanup behavior.


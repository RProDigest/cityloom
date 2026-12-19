## Submission

This is the first submission of 'cityloom'.

## R CMD check results

0 errors | 0 warnings | 1 note

* checking CRAN incoming feasibility ... NOTE
  New submission

## Test environments

* local: Ubuntu 24.04, R 4.3.3 (`R CMD check --as-cran`: 0 errors, 0 warnings)
* GitHub Actions: macOS (release), Windows (release), Ubuntu (devel,
  release, oldrel-1)
* win-builder: R-devel

## Notes for the reviewers

* Examples, tests and vignettes use only the bundled synthetic data
  (`loomtown` and `inst/extdata/loomtown_gtfs.zip`); nothing is downloaded.
* Files are written only to `tempdir()` in examples, tests and vignettes.
* `write_gtfs()` writes a zip file only when the user gives a path ending
  in `.zip`; its example writes a folder under `tempdir()`.
* Functions that draw random numbers (`graph_waxman()`, `loom_split()`) do
  not set a seed; users call `set.seed()` themselves.

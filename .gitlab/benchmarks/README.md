# Microbenchmarks

The pipeline runs [sirun](https://github.com/DataDog/sirun) microbenchmarks
from `benchmark/sirun/` on the Benchmarking Platform, and compares them
against a baseline to detect regressions on every PR. The comparison is posted
as a PR comment; it does not fail the pipeline.

Files in this directory:

- **`container/`**: Dockerfile and install script for the benchmarks CI image.
- **`steps/`**: The pipeline's step scripts. `run-benchmarks.sh` clones the
  candidate and baseline revisions of this repo, builds each with
  `npm install && npm run build`, and runs `benchmark/sirun/runall.sh` in each.
  `analyze-results.sh` converts and analyzes the ndjson results with
  `benchmark_analyzer`, `upload-results-to-s3.sh` uploads the artifacts, and
  `post-pr-comment.sh` posts the comparison on the PR.

Execution flow on each PR:

1. The `benchmarks` job runs the steps above in order, in the image pinned as
   `MICROBENCHMARKS_CI_IMAGE` in [`../benchmarks.yml`](../benchmarks.yml).
2. `run-benchmarks.sh` resolves the baseline branch with
   `github-find-merge-into-branch`, the same merge-into lookup the Benchmarking
   Platform uses, and skips the baseline when there is none (for example on
   `main`).
3. `analyze-results.sh` converts the sirun results for the Benchmarking
   Platform, analyzes each side, and writes a pairwise comparison when a
   baseline ran.
4. The S3 upload and PR comment steps tolerate failure (`|| :`), so a problem
   in either does not fail the benchmark job.

## How to Add a Benchmark

1. Add a subdirectory to `benchmark/sirun/` with a `meta.json` sirun
   experiment config (see [`initialize/meta.json`](../../benchmark/sirun/initialize/meta.json))
   and the JS driver it runs. Each key under `variants` runs as a separate
   scenario.
2. Verify it runs locally (see below). `runall.sh` runs every subdirectory,
   so no config change is needed.

New benchmarks that don't exist on the baseline branch are skipped from the
baseline comparison on the first run.

## How to Update a Benchmark

Edit the scenario's files in `benchmark/sirun/`. `runall.sh` runs whatever
subdirectories exist there, so no config change is needed to add, edit, or
remove a benchmark. Edit `steps/` only when the flow itself changes (fetch,
run, analyze, upload), and `container/` only when the toolchain changes. The
Node.js major version the benchmarks install is `MAJOR_VERSION` in the
`benchmarks` job's `variables` in [`../benchmarks.yml`](../benchmarks.yml).

## How to Mark a Benchmark as Flaky

There is no regression gate in this suite: the PR comment is informational,
so a noisy scenario never fails the pipeline, and there is no flaky list. If a
scenario is too noisy to compare, fix or remove it in `benchmark/sirun/`. The
analyzer settings (`UNCONFIDENCE_THRESHOLD`, `DISABLE_NHST`) live in
[`steps/analyze-results.sh`](steps/analyze-results.sh) if the comparison output
needs tuning.

## How to Run a Benchmark Locally

Build the repo the way the job does, then run the sirun suite with the same
entry point, from the repository root:

```bash
npm install
npm run build
cd benchmark/sirun
MAJOR_VERSION=22 ./runall.sh
```

`runall.sh` pins each variant to a dedicated core with `taskset` and writes
`results.ndjson`. The analysis steps need tools that only exist in the CI
image (`benchmark_analyzer`, `github-find-merge-into-branch`, `pr-commenter`).

## How to Rebuild the CI Image

The `MICROBENCHMARKS_CI_IMAGE` used by the benchmarks job is built from
`container/`. Rebuild and repin it whenever `container/` changes.

1. Edit the files under `container/`. Push the branch.
2. On the pipeline, run the manual `build-benchmark-ci-images` job. It is
   defined by
   [`build-ci-images.template.yml`](https://github.com/DataDog/benchmarking-platform-tools/blob/main/images/templates/gitlab/build-ci-images.template.yml)
   and pushes `registry.ddbuild.io/ci/benchmarking-platform:dd-wasm-js-rewriter-<pipeline id>`.
3. Copy the produced tag, and pin `MICROBENCHMARKS_CI_IMAGE` in
   [`../benchmarks.yml`](../benchmarks.yml) to it:

```yaml
MICROBENCHMARKS_CI_IMAGE: registry.ddbuild.io/ci/benchmarking-platform:dd-wasm-js-rewriter-<pipeline id>
```

4. Push the update and verify a green pipeline before merging.

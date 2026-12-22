#!/usr/bin/env bash

set -ex

# Benchmark analyzer config

export UNCONFIDENCE_THRESHOLD=2.0  # Don’t report regressions smaller than 2%
export DISABLE_NHST=1
export CI_TYPE=theoretical
export MD_REPORT_ONLY_CHANGES=1

CPU_MODEL=$(cat "$ARTIFACTS_DIR/lscpu.txt" | grep -Eo 'Model name: .*' | sed 's/Model name://' | awk '{$1=$1;print}')
CI_JOB_DATE=$(date +%s)

if [ -z "$CPU_MODEL" ]; then
  echo "FAIL! Failed to extract CPU_MODEL from lscpu.txt"
  exit 1
fi

# -- Analyze candidate branch results

CANDIDATE_BRANCH=$UPSTREAM_BRANCH
CANDIDATE_SRC="/app/candidate/"
CANDIDATE_RESULTS="$ARTIFACTS_DIR/candidate.ndjson"

# Get commit SHA for candidate branch
cd "$CANDIDATE_SRC/benchmark/sirun"
CANDIDATE_COMMIT_SHA=$(git rev-parse --short HEAD)

benchmark_analyzer convert \
  --extra-params="{\
  \"config\":\"candidate\", \
  \"cpu_model\":\"$CPU_MODEL\", \
  \"ci_job_date\":\"$CI_JOB_DATE\", \
  \"ci_job_id\":\"$CI_JOB_ID\", \
  \"ci_pipeline_id\":\"$CI_PIPELINE_ID\", \
  \"git_commit_sha\":\"$CANDIDATE_COMMIT_SHA\", \
  \"git_commit_date\":\"$CANDIDATE_COMMIT_DATE\", \
  \"git_branch\":\"$CANDIDATE_BRANCH\"\
  }" \
  --framework=Sirun \
  --outpath="$ARTIFACTS_DIR/candidate.converted.json" \
  "$CANDIDATE_RESULTS"

benchmark_analyzer analyze \
  --format=md \
  --outpath="$ARTIFACTS_DIR/candidate-analysis.md" \
 "$ARTIFACTS_DIR/candidate.converted.json"


# -- Analyze baseline branch results

BASELINE_SRC="/app/baseline/"
if [ -d $BASELINE_SRC ]; then
  BASELINE_BRANCH=$(github-find-merge-into-branch --for-repo="$UPSTREAM_PROJECT_NAME" --for-pr="$UPSTREAM_BRANCH" || :)
  BASELINE_RESULTS="$ARTIFACTS_DIR/baseline.ndjson"

  # Get commit SHA for baseline branch
  cd "$BASELINE_SRC/benchmark/sirun"
  BASELINE_COMMIT_SHA=$(git rev-parse --short HEAD)

  benchmark_analyzer convert \
    --extra-params="{\
    \"config\":\"baseline\", \
    \"cpu_model\":\"$CPU_MODEL\", \
    \"ci_job_date\":\"$CI_JOB_DATE\", \
    \"ci_job_id\":\"$CI_JOB_ID\", \
    \"ci_pipeline_id\":\"$CI_PIPELINE_ID\", \
    \"git_commit_sha\":\"$BASELINE_COMMIT_SHA\", \
    \"git_commit_date\":\"$BASELINE_COMMIT_DATE\", \
    \"git_branch\":\"$BASELINE_BRANCH\"\
    }" \
    --framework=Sirun \
    --outpath="$ARTIFACTS_DIR/baseline.converted.json" \
    "$BASELINE_RESULTS"

  benchmark_analyzer analyze \
    --format=md \
    --outpath="$ARTIFACTS_DIR/baseline-analysis.md" \
   "$ARTIFACTS_DIR/baseline.converted.json"
fi


# -- Compare results between baseline and candidate branches

if [ -d $BASELINE_SRC ]; then
  benchmark_analyzer compare pairwise \
    --baseline='{"config":"baseline"}' \
    --candidate='{"config":"candidate"}' \
    --format=md-nodejs \
    --outpath="$ARTIFACTS_DIR/comparison-baseline-vs-candidate.md" \
   "$ARTIFACTS_DIR/baseline.converted.json" "$ARTIFACTS_DIR/candidate.converted.json"
fi

#!/usr/bin/env bash

set -ex

# -- Candidate release

CANDIDATE_SRC="/app/candidate"
CANDIDATE_BRANCH=$UPSTREAM_BRANCH
CANDIDATE_COMMIT_SHA=$UPSTREAM_COMMIT_SHA

if test -f ~/.nvm/nvm.sh; then
  source ~/.nvm/nvm.sh
else
  source /usr/local/nvm/nvm.sh
fi

source ~/.cargo/env

# Clone your candidate release
git clone --branch $CANDIDATE_BRANCH https://github.com/DataDog/dd-wasm-js-rewriter/ "$CANDIDATE_SRC" && \
  cd "$CANDIDATE_SRC" && \
  git checkout $CANDIDATE_COMMIT_SHA

# Build candidate release
npm install
npm run build

# Run benchmarks for candidate release
cd "$CANDIDATE_SRC/benchmark/sirun"
./runall.sh

# Save results to artifacts directory
cp results.ndjson "$ARTIFACTS_DIR/candidate.ndjson"

# -- Baseline release

BASELINE_SRC="/app/baseline"
BASELINE_BRANCH=$(github-find-merge-into-branch --for-repo="$UPSTREAM_PROJECT_NAME" --for-pr="$UPSTREAM_BRANCH" || :)

if [ ! -z "$BASELINE_BRANCH" ]; then
  cd "$CANDIDATE_SRC"
  BASELINE_COMMIT_SHA=$(git merge-base origin/$BASELINE_BRANCH origin/$CANDIDATE_BRANCH)

  # Clone your baseline release
  git clone --branch $BASELINE_BRANCH https://github.com/DataDog/dd-wasm-js-rewriter/ "$BASELINE_SRC" && \
    cd "$BASELINE_SRC" && \
    git checkout $BASELINE_COMMIT_SHA

  # Build baseline release
  npm install
  npm run build

  # Run benchmarks for baseline release
  cd "$BASELINE_SRC/benchmark/sirun"
  ./runall.sh

  # Save results to artifacts directory
  cp results.ndjson "$ARTIFACTS_DIR/baseline.ndjson"
fi

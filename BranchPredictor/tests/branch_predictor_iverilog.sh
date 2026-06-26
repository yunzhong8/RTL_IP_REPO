#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
UNIT_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
BUILD_DIR="$UNIT_DIR/build/tests/branch_predictor_iverilog"

mkdir -p "$BUILD_DIR"

iverilog -g2012 \
  -o "$BUILD_DIR/BranchPredictor_iverilog_tb.vvp" \
  "$UNIT_DIR/BranchPredictor/BranchPredictor.v" \
  "$UNIT_DIR/BranchPredictor/tests/rtl/BranchPredictor_iverilog_tb.v"

vvp "$BUILD_DIR/BranchPredictor_iverilog_tb.vvp"

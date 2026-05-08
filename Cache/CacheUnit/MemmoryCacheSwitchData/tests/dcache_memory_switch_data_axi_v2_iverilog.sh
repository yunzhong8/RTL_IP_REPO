#!/usr/bin/env bash
set -euo pipefail

test_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
unit_dir="$(git -C "$test_dir" rev-parse --show-toplevel)"
build_dir="$unit_dir/build/tests/dcache_memory_switch_data_axi_v2_iverilog"

mkdir -p "$build_dir"

iverilog -g2012 \
    -o "$build_dir/DCacheMemorySwitchDataAxiV2_iverilog_tb.vvp" \
    "$test_dir/rtl/DCacheMemorySwitchDataAxiV2_iverilog_tb.v" \
    "$unit_dir/Cache/CacheUnit/MemmoryCacheSwitchData/dcache/DCacheMemorySwitchDataAxiV2.v" \
    "$unit_dir/counter/counter.v" \
    "$unit_dir/Reg/CReg.v" \
    "$unit_dir/deCodeer/log2nDecoder.v"

vvp "$build_dir/DCacheMemorySwitchDataAxiV2_iverilog_tb.vvp"

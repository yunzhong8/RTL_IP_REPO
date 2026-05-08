#!/usr/bin/env bash
set -euo pipefail

test_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
unit_dir="$(git -C "$test_dir" rev-parse --show-toplevel)"
build_dir="$unit_dir/build/tests/dcache_memory_switch_data_dram_iverilog"

mkdir -p "$build_dir"

iverilog -g2012 \
    -o "$build_dir/DCacheMemorySwitchDataDram_iverilog_tb.vvp" \
    "$test_dir/rtl/DCacheMemorySwitchDataDram_iverilog_tb.v" \
    "$unit_dir/Cache/CacheUnit/MemmoryCacheSwitchData/dcache/DCacheMemorySwitchDataDram.v"

vvp "$build_dir/DCacheMemorySwitchDataDram_iverilog_tb.vvp"

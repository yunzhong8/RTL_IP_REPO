#!/usr/bin/env bash
set -euo pipefail

test_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
unit_dir="$(git -C "$test_dir" rev-parse --show-toplevel)"
build_dir="$unit_dir/build/tests/cache_memory_switch_data_dram_iverilog"

mkdir -p "$build_dir"

iverilog -g2012 \
    -o "$build_dir/CacheMemorySwitchDataDram_iverilog_tb.vvp" \
    "$test_dir/rtl/CacheMemorySwitchDataDram_iverilog_tb.v" \
    "$unit_dir/Cache/CacheUnit/MemmoryCacheSwitchData/Icache/ICacheMemorySwitchDataDram.v" \
    "$unit_dir/counter/counter.v" \
    "$unit_dir/Reg/CReg.v" \
    "$unit_dir/deCodeer/log2nDecoder.v"

vvp "$build_dir/CacheMemorySwitchDataDram_iverilog_tb.vvp"

#!/usr/bin/env bash
set -euo pipefail

test_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
unit_dir="$(git -C "$test_dir" rev-parse --show-toplevel)"
build_dir="$unit_dir/build/tests/cache_memory_switch_data_dram"

mkdir -p "$build_dir"

verilator --cc --exe --build -Wall -Wno-fatal \
    --top-module ICacheMemorySwitchDataDram \
    -Mdir "$build_dir/obj_dir" \
    "$unit_dir/Cache/CacheUnit/MemmoryCacheSwitchData/Icache/ICacheMemorySwitchDataDram.v" \
    "$unit_dir/counter/counter.v" \
    "$unit_dir/Reg/CReg.v" \
    "$unit_dir/deCodeer/log2nDecoder.v" \
    "$test_dir/rtl/CacheMemorySwitchDataDram_cpp_tb.cpp"

"$build_dir/obj_dir/VICacheMemorySwitchDataDram"

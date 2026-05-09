#!/usr/bin/env bash
set -euo pipefail

test_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_dir="$(git -C "$test_dir" rev-parse --show-toplevel)"
if [ -d "$repo_dir/unit/Cache" ]; then
    unit_dir="$repo_dir/unit"
else
    unit_dir="$repo_dir"
fi
build_dir="$unit_dir/build/tests/state_dcache_iverilog"

mkdir -p "$build_dir"

iverilog -g2012 \
    -o "$build_dir/StateDCacheDataPath_iverilog_tb.vvp" \
    "$test_dir/rtl/StateDCacheDataPath_iverilog_tb.v" \
    "$unit_dir/Cache/DCache/StateDCache/StateDCacheDataPath.v" \
    "$unit_dir/Cache/DCache/StateDCache/DCacheHitStateCtrl.v" \
    "$unit_dir/Cache/DCache/StateDCache/DCacheNotHitStateCtrl.v" \
    "$unit_dir/Cache/DCache/StateDCache/DCacheMMIOStateCtrl.v" \
    "$unit_dir/Cache/CacheUnit/MemmoryCacheSwitchData/dcache/DCacheMemorySwitchDataAxiV2.v" \
    "$unit_dir/Cache/CacheUnit/cacheTable/dcache/cache_table.v" \
    "$unit_dir/Cache/CacheUnit/cacheTable/dcache/cache_way.v" \
    "$unit_dir/Ram/dram.v" \
    "$unit_dir/deCodeer/log2nDecoder.v" \
    "$unit_dir/Cache/CacheUnit/repalceWayId/Rand.v"

vvp "$build_dir/StateDCacheDataPath_iverilog_tb.vvp"

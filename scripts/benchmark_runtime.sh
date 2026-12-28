#!/usr/bin/env bash
set -eu
run() { echo "=== $*"; lua5.1 scripts/benchmark_runtime.lua "$@"; }
for name in parked closed queue pins focus flare; do run "$name"; done
for hz in 60 144; do
    run network 1 "$hz" 10 45 detail solo regional
    run network 2 "$hz" 10 45 detail party regional 30 public default mixed
    run network 5 "$hz" 10 60 budgetdetail party regional 30 public default mixed
    run network 20 "$hz" 10 65 detail solo regional
done

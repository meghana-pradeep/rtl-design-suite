#!/usr/bin/env bash
# Run every self-checking testbench with Icarus Verilog.
# Usage: ./run_tests.sh   (equivalent to `make test`)
set -u
cd "$(dirname "$0")"

if ! command -v iverilog >/dev/null 2>&1; then
    echo "iverilog not found. Install it, e.g.: sudo apt-get install -y iverilog" >&2
    exit 1
fi

mkdir -p build
fail=0
for t in alu up_down_counter universal_shift_register \
         seq_detector_moore seq_detector_mealy pwm_generator; do
    echo "=== tb_${t} ==="
    if iverilog -g2005 -Wall -o "build/tb_${t}.vvp" "rtl/${t}.v" "tb/tb_${t}.v"; then
        vvp "build/tb_${t}.vvp" || fail=1
    else
        fail=1
    fi
done

if [ "$fail" -ne 0 ]; then
    echo "RESULT: FAIL"
    exit 1
fi
echo "RESULT: ALL TESTBENCHES PASSED"

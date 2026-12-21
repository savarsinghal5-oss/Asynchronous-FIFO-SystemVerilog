#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p build results
run_case() {
    iverilog -g2012 -Wall -s tb_fifo -Ptb_fifo.WH="$1" -Ptb_fifo.RH="$2" \
        -o build/test.vvp rtl/async_fifo.sv tb/tb_fifo.sv
    shift 2
    vvp build/test.vvp "$@"
}
run_case 4 8 +wave
run_case 8 4
run_case 6 10

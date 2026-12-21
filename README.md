# Dual-clock FIFO · 16 × 8 bits

## Run on macOS

Extract the archive. Open Terminal in the folder containing run.sh (in Finder, Control-click the folder and choose New Terminal at Folder under Services). If brew is missing, install Homebrew from https://brew.sh and follow its printed shell setup steps.

```sh
brew install icarus-verilog
bash run.sh
```

Look for three PASS lines. The script compiles each case separately and stops on failure. The included results/reference.txt was produced with Icarus Verilog 12 on Linux. Random counts can vary with simulator version. The script regenerates results/boundary.vcd. Open the folder in VS Code to browse the code.

## How to use the module

The source is rtl/async_fifo.sv. Drive reset_n low at startup, then high with both clocks running. Hold each enable low for the first two rising edges of its own clock after release. Reset discards all queued data. Each clock domain has its own reset release synchronizer.

| Rising edge | Acceptance after reset release | Effect |
| --- | --- | --- |
| wr_clk | wr_en and full is low | Store wr_data at the current write address |
| rd_clk | rd_en and empty is low | Update rd_data with the oldest unread byte after the edge |

A blocked request leaves the local pointer in place. rd_data holds its previous value between accepted reads. Sample the flag before the active edge to determine acceptance. Requests held high repeat at each eligible edge.

## Follow a byte through the design

1. The low four binary pointer bits select one of 16 slots. The fifth bit distinguishes the next trip around the buffer. A write to slot 15 advances the address to 0.
2. Each domain registers its next pointer in Gray code using binary XOR (binary shifted right one). Adjacent pointer values differ by one bit. Two flip-flops in the opposite domain sample that value. The data itself stays in the dual-port storage until read.
3. Empty asserts when the next read pointer matches the synchronized write pointer. Full asserts when the next write pointer leads the synchronized read pointer by 16 positions. In Gray code this flips the upper two bits. For example, binary 0 and 16 encode as 00000 and 11000.
4. Synchronization and registered flags take time. A newly written byte may remain invisible to the reader for several clocks. A freed slot may likewise take several clocks to become available.

## Check the evidence

Open results/boundary.vcd in a VCD viewer such as GTKWave. Expand tb_fifo and add wr_clk, wr_en, wr_data, full, rd_clk, rd_en, rd_data and empty. Under dut add wr_bin and rd_bin. Set the data radix to hexadecimal.

First find the three empty reads. Then watch 00 through 0F enter storage. Full rises on the sixteenth write. The next three attempts (10, 11, 12) leave wr_bin at 16. During the drain the first accepted read produces 00 and the last produces 0F. Empty then rises. The trace stops before random traffic to keep the boundary easy to inspect.

The independent queue in tb/tb_fifo.sv records every accepted write. On each accepted read the checker removes the oldest expected value and compares it with the registered output after 1 ns. This catches mismatches, including loss or reordering of distinct values. Capacity checks, the final drain and equal totals catch excess or missing transactions. Each case drives 2,000 randomized request cycles per side after the directed tests.

The write/read periods in ns are 8/16, 16/8 and 12/20. The 1 ns phase offset keeps edges distinct for the shared testbench queue. Preserve even half-periods if modifying these cases. Each run requires at least 128 reads, enough for eight passes through storage.

This is RTL simulation. Hardware implementation still needs target-specific memory inference checks, timing constraints on Gray bus skew and delay, and clock-domain crossing review. Digital simulation cannot establish metastability reliability.

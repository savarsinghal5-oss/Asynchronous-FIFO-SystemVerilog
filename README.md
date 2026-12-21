# Asynchronous FIFO Design and Verification using SystemVerilog

## 1. Project Overview

This project implements a 16-depth, 8-bit asynchronous First-In,
First-Out (FIFO) buffer for transferring data between two independent
clock domains.

The design uses Gray-coded pointers, two-stage flip-flop synchronizers
and independent read and write control logic to manage clock domain
crossing (CDC).

Functional verification is performed using a self-checking SystemVerilog
testbench with directed and randomized test scenarios across multiple
clock configurations.

## 2. Design Specifications

| Parameter | Specification |
|---|---|
| Hardware Description Language | SystemVerilog |
| FIFO Architecture | Dual-clock asynchronous FIFO |
| Data Width | 8 bits |
| FIFO Depth | 16 entries |
| Storage Capacity | 128 bits |
| Pointer Width | 5 bits |
| Pointer Encoding | Binary and Gray code |
| Synchronization | Two-stage flip-flop synchronizers |
| Reset | Active-low with synchronized release |
| Overflow Protection | Full flag |
| Underflow Protection | Empty flag |
| Verification | Self-checking randomized testbench |
| Simulator | Icarus Verilog |
| Waveform Viewer | Surfer / GTKWave |

## 3. FIFO Architecture

The FIFO consists of independent read and write control circuits,
dual-port storage and pointer synchronization logic.

```mermaid
flowchart TD
    A[Write Data] --> B[Write Control]
    B --> C[16 x 8 Dual-Port Storage]
    C --> D[Read Control]
    D --> E[Read Data]

    B --> F[Write Gray Pointer]
    F --> G[Two-Stage Synchronizer]
    G --> H[Empty Flag Logic]
    H --> D

    D --> I[Read Gray Pointer]
    I --> J[Two-Stage Synchronizer]
    J --> K[Full Flag Logic]
    K --> B
```

### Write Domain

- Operates on the rising edge of `wr_clk`.
- Accepts data when `wr_en` is asserted and `full` is low
  after reset initialization.
- Updates the binary and Gray-coded write pointers.
- Prevents additional writes when the FIFO is full.

### Read Domain

- Operates on the rising edge of `rd_clk`.
- Accepts reads when `rd_en` is asserted and `empty` is low
  after reset initialization.
- Returns the oldest unread data.
- Prevents additional reads when the FIFO is empty.

## 4. Clock Domain Crossing (CDC)

### Gray Code Conversion

Binary pointers are converted into Gray code before crossing clock
domains.

```systemverilog
gray = binary ^ (binary >> 1);
```

Adjacent Gray code values differ by only one bit, reducing the
possibility of inconsistent pointer sampling across clock domains.

### Pointer Synchronization

Each Gray-coded pointer passes through a two-stage synchronizer
in the opposite clock domain.

- Write pointers are synchronized into the read clock domain.
- Read pointers are synchronized into the write clock domain.
- Independent reset release synchronizers initialize each domain.

Synchronization introduces latency. Consequently, full and empty
flags may remain asserted for several clock cycles after the
corresponding condition has changed in the opposite domain.

### Full and Empty Detection

| Condition | Detection Method |
|---|---|
| Empty | Next read Gray pointer equals synchronized write Gray pointer |
| Full | Next write Gray pointer equals synchronized read Gray pointer with its two most significant bits inverted |

The lower four binary pointer bits select the storage address.
The fifth bit distinguishes successive passes through the FIFO.

## 5. Module Interface

| Signal | Direction | Width | Description |
|---|---|---|---|
| `wr_clk` | Input | 1 | Write clock |
| `rd_clk` | Input | 1 | Read clock |
| `reset_n` | Input | 1 | Active-low reset |
| `wr_en` | Input | 1 | Write enable |
| `rd_en` | Input | 1 | Read enable |
| `wr_data` | Input | 8 | Input data |
| `rd_data` | Output | 8 | Registered output data |
| `full` | Output | 1 | FIFO full indicator |
| `empty` | Output | 1 | FIFO empty indicator |

## 6. Verification Methodology

A self-checking SystemVerilog testbench uses an independent
reference queue to verify FIFO behaviour.

Every accepted write is recorded in the reference queue.
For each accepted read, the output is compared against the oldest
expected value after a 1 ns sampling delay.

### Directed Test Cases

- Reset and initialization
- FIFO filling to maximum capacity
- Overflow protection
- FIFO draining to empty
- Underflow protection
- Sequential data integrity
- Pointer wraparound

### Randomized Verification

- 2,000 randomized request cycles per clock domain per configuration
- Independent read and write requests
- Three different clock configurations
- Automatic data comparison using a reference queue
- Final FIFO drain and transaction count comparison

A 1 ns phase offset separates clock edges to avoid simultaneous
updates to the shared testbench reference queue.

## 7. Simulation Results

All three clock configurations passed functional simulation.

| Write Period | Read Period | Accepted Writes | Accepted Reads | Status |
|---|---|---:|---:|---|
| 8 ns | 16 ns | 742 | 742 | PASS |
| 16 ns | 8 ns | 769 | 769 | PASS |
| 12 ns | 20 ns | 879 | 879 | PASS |
| **Total** | | **2,390** | **2,390** | **PASS** |

### Verification Summary

- **3/3 clock configurations passed**
- **2,390 accepted writes**
- **2,390 corresponding reads verified**
- **Zero reported data mismatches**
- **Overflow and underflow protection exercised**

Randomized transaction counts may vary across simulator versions.

[View simulation reference results](results/reference.txt)

## 8. Waveform Analysis

The following waveform was captured using Surfer during the
directed boundary test.

![Asynchronous FIFO Simulation Waveform](results/fifo_waveform.png)

### Waveform Observations

| Operation | Observed Behaviour |
|---|---|
| Reset | Read and write domains initialize independently |
| Write Operation | Write pointer advances with accepted writes |
| FIFO Full | Full flag asserts after 16 accepted writes |
| Overflow Protection | Additional write requests are blocked |
| Read Operation | Data is retrieved in FIFO order |
| Data Integrity | Values from 0x00 to 0x0F are read sequentially |
| FIFO Empty | Empty flag asserts after the final accepted read |
| Underflow Protection | Additional read requests are blocked |
| Pointer Synchronization | Synchronization latency is visible |

The waveform captures the directed boundary test before randomized
traffic begins.

[Download VCD waveform](results/boundary.vcd)

## 9. Repository Structure

| File | Description |
|---|---|
| [rtl/async_fifo.sv](rtl/async_fifo.sv) | Asynchronous FIFO RTL implementation |
| [tb/tb_fifo.sv](tb/tb_fifo.sv) | Self-checking SystemVerilog testbench |
| [results/boundary.vcd](results/boundary.vcd) | Simulation waveform data |
| [results/fifo_waveform.png](results/fifo_waveform.png) | Waveform visualization |
| [results/reference.txt](results/reference.txt) | Reference simulation results |
| [run.sh](run.sh) | Automated compilation and simulation script |
| README.md | Project documentation |

## 10. Tools and Technologies

- SystemVerilog
- Icarus Verilog
- Surfer
- GTKWave (alternative waveform viewer)
- Visual Studio Code
- Git and GitHub

## 11. Running the Simulation

### Clone the Repository

```bash
git clone https://github.com/savarsinghal5-oss/Asynchronous-FIFO-SystemVerilog.git
cd Asynchronous-FIFO-SystemVerilog
```

### Install Dependencies on macOS

```bash
brew install icarus-verilog
brew install surfer
```

### Compile and Simulate

```bash
bash run.sh
```

The simulation script compiles and executes all three clock
configurations and stops if a test fails.

Successful execution produces three PASS messages.

### View Waveforms

Using Surfer:

```bash
surfer results/boundary.vcd
```

Alternatively, using GTKWave:

```bash
gtkwave results/boundary.vcd
```

## 12. Reset and Operating Requirements

- Assert `reset_n` low during initialization.
- Release reset with both clocks running.
- Hold each enable low for the first two rising edges of its
  respective clock following reset release.
- Reset discards all previously queued data.
- Blocked requests leave the corresponding pointer unchanged.
- The registered read output retains its previous value between
  accepted reads.

## 13. Limitations and Future Scope

The current implementation has been functionally verified through
RTL simulation.

Further development opportunities include:

- Parameterizable FIFO depth and data width
- SystemVerilog Assertions (SVA)
- Functional and code coverage analysis
- Formal verification of FIFO properties
- FPGA synthesis and implementation
- Static timing analysis
- Target-specific memory inference verification
- Gray code bus skew and delay constraints
- Structural CDC analysis

Digital RTL simulation alone cannot establish physical
metastability reliability or hardware timing closure.

## Author

**Savar Singhal**

[GitHub Profile](https://github.com/savarsinghal5-oss)

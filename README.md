# 32-Point Radix-2 DIF FFT Processor

A synthesizable **32-point Radix-2 Decimation-in-Frequency (DIF) FFT processor** implemented in **Verilog-2001** using an iterative, single-bank architecture with fixed-point complex arithmetic.

## Project Overview

This project implements a hardware 32-point FFT processor based on the Radix-2 DIF FFT algorithm. The main architectural objective is to build a reusable FFT datapath rather than instantiate a separate hardware network for every FFT stage.

The processor uses a **single physical processing stage containing 16 parallel DIF butterflies**. This stage is reused for all five FFT stages, with a 32-word register bank storing the intermediate results between successive passes.

The project currently focuses on building and characterizing the baseline architecture through RTL verification, synthesis, timing analysis, and implementation analysis. **Architecture optimization is intentionally deferred until the baseline implementation has been fully characterized.**

### Key Highlights

- Designed and implemented a **32-point Radix-2 DIF FFT processor in Verilog-2001** using a single-bank iterative architecture with 16 parallel butterflies reused across all 5 FFT stages.
- Implemented **32-bit signed Q16.16 fixed-point complex arithmetic**, including special handling for important twiddle factors and dedicated twiddle-factor memory.
- Completed **RTL verification, elaboration, RTL schematic analysis, synthesis, and initial FPGA resource characterization**. Timing constraints, timing analysis, and implementation analysis are the next stages.

## 1. Architecture

The processor follows a **single-bank feedback architecture**:

```text
                    Input Data
                         │
                         ▼
                ┌─────────────────┐
                │  Register Bank  │
                │    32 Words     │
                └────────┬────────┘
                         │
                         ▼
                ┌─────────────────┐
                │   Stage1_DIF    │
                │ 16 Butterflies  │
                └────────┬────────┘
                         │
                         ▼
                ┌─────────────────┐
                │  Register Bank  │
                └────────┬────────┘
                         │
                         ▼
                   Stage 1 / 2 / 3
                         │
                         ▼
                ┌─────────────────┐
                │   Stage1_DIF    │
                │  Reused Hardware│
                └────────┬────────┘
                         │
                         ▼
                       Stage 4
                         │
                         ▼
                       Output
```

There is only **one physical 16-butterfly stage**. The register bank separates consecutive FFT stages and stores the intermediate results.

This allows the same datapath hardware to perform all five stages:

```text
Stage 0 → Stage 1 → Stage 2 → Stage 3 → Stage 4
```

## 2. FFT Configuration

| Parameter | Value |
|---|---|
| FFT Size | 32-point |
| Algorithm | Radix-2 Decimation-in-Frequency |
| Architecture | Iterative / Single-bank |
| Physical Butterflies | 16 |
| FFT Stages | 5 |
| Arithmetic | Signed Fixed-point |
| Data Width | 32-bit |
| Fixed-point Format | Q16.16 |
| HDL | Verilog-2001 |
| Target FPGA Family | AMD/Xilinx Artix-7 |
| Target Device | `xc7a35tcpg236-1` |
| FPGA Tool | Vivado 2025.1 |

## 3. Radix-2 DIF Butterfly

For two complex inputs

```text
A = AR + jAI
B = BR + jBI
```

the Radix-2 DIF butterfly computes:

```text
Y0 = A + B
Y1 = (A - B) × W
```

where `W` is the appropriate FFT twiddle factor.

The difference is:

```text
DR = AR - BR
DI = AI - BI
```

For:

```text
W = WR + jWI
```

the complex multiplication is:

```text
P1 = DR × WR
P2 = DI × WI
P3 = DR × WI
P4 = DI × WR

Y1R = P1 - P2
Y1I = P3 + P4
```

The implementation uses 64-bit intermediate multiplication results before converting the result back to the 32-bit Q16.16 representation.

## 4. Special Twiddle Cases

The butterfly includes special modes for twiddle factors that do not require a general complex multiplication.

### W = 1

```text
Y1 = A - B
```

Therefore:

```text
Y1R = DR
Y1I = DI
```

### W = -j

```text
Y1 = (A - B)(-j)
```

Therefore:

```text
Y1R = DI
Y1I = -DR
```

For other twiddle factors, the general complex multiplication path is used.

## 5. Fixed-Point Representation

The processor uses **32-bit signed Q16.16 arithmetic**.

```text
31                    16 15                     0
┌──────────────────────┬────────────────────────┐
│      Integer (16)    │     Fraction (16)      │
└──────────────────────┴────────────────────────┘
```

Examples:

```text
 1.0  → 00010000
 2.0  → 00020000
 0.5  → 00008000
-1.0  → FFFF0000
```

A Q16.16 × Q16.16 multiplication produces a wider intermediate result. The implementation selects the appropriate 32-bit portion to return the result to Q16.16 format.

The current implementation uses **truncation** during this scaling operation.

## 6. Register Bank

The design uses a 32-word register bank for storing intermediate FFT data.

Each location contains:

```text
32-bit Real
32-bit Imaginary
```

Therefore:

```text
32 × 32-bit Real
32 × 32-bit Imaginary
```

giving **2048 data flip-flops**.

The register bank provides the stage boundary:

```text
Stage → Register Bank → Stage
```

This separates consecutive processing stages and allows the same butterfly hardware to be reused.

## 7. Butterfly Arrangement

The 16 physical butterflies use a fixed input geometry:

```text
BF0  :  0  ↔ 16
BF1  :  1  ↔ 17
BF2  :  2  ↔ 18
...
BF15 : 15  ↔ 31
```

The outputs of each butterfly are packed into adjacent register-bank locations:

```text
BF0  → Y0 → location 0
        Y1 → location 1

BF1  → Y0 → location 2
        Y1 → location 3

...

BF15 → Y0 → location 30
        Y1 → location 31
```

This stage-level data arrangement allows the fixed physical butterfly geometry to be reused for subsequent FFT stages.

## 8. Twiddle Factors

The processor uses a dedicated twiddle-factor memory containing the required 32-point FFT coefficients:

\[
W_{32}^{k}=e^{-j2\pi k/32}
\]

for `k = 0 ... 15`.

The coefficients are stored using signed Q16.16 representation.

### Twiddle Address Patterns

```text
Stage 0:
0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15

Stage 1:
0 0 2 2 4 4 6 6 8 8 10 10 12 12 14 14

Stage 2:
0 0 0 0 4 4 4 4 8 8 8 8 12 12 12 12

Stage 3:
0 0 0 0 0 0 0 0 8 8 8 8 8 8 8 8

Stage 4:
0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
```

## 9. Control and Processing Sequence

The top-level controller uses:

- `clk`
- `rst`
- `en`
- `start`
- `busy`
- `output_valid`
- `stage_counter`

When a valid `start` is received while the processor is idle, the input data is loaded into the register bank.

The processor then performs the five FFT stages:

```text
Clock 1:
Input → Register Bank

Clock 2:
Stage 0 → Register Bank

Clock 3:
Stage 1 → Register Bank

Clock 4:
Stage 2 → Register Bank

Clock 5:
Stage 3 → Register Bank

Clock 6:
Stage 4 → Register Bank
```

After the final stage:

```text
busy         = 0
output_valid = 1
```

`output_valid` is asserted as a one-cycle completion pulse.

## 10. Output Ordering

A Radix-2 DIF FFT naturally produces its final results in bit-reversed order internally.

The top-level output mapping converts the internally stored results into natural FFT frequency-bin order:

```text
X[0], X[1], X[2], ... , X[31]
```

## 11. Top-Level Interface

The top-level module is:

```text
FFT32_Top_SingleBank
```

### Inputs

```text
clk
rst
en
start
input_real
input_imag
```

### Outputs

```text
output_real
output_imag
busy
output_valid
```

The current FFT data interface uses flattened 1024-bit buses. Each sample occupies 32 bits in the real and imaginary buses.

The wide parallel interface is primarily intended for RTL simulation and architectural verification rather than a practical FPGA pin-level interface.

## 12. RTL Modules

```text
rtl/
├── Butterfly.v
├── FFT_TOP.v
├── Memory Bank.v
├── Stage.v
└── Twiddle_Memory.v
```

- **Butterfly.v** — Radix-2 DIF butterfly and complex multiplication.
- **Stage.v** — 16 parallel butterflies and stage-level data arrangement.
- **Memory Bank.v** — 32-word register bank for intermediate FFT data.
- **Twiddle_Memory.v** — Twiddle-factor storage.
- **FFT_TOP.v** — Top-level control, stage sequencing, register-bank feedback, and output handling.

## 13. Verification

The processor has been functionally verified using RTL simulation.

Verification covers:

- FFT computation
- Fixed-point arithmetic
- Complex multiplication
- Twiddle-factor selection
- Special twiddle modes
- Stage sequencing
- Register-bank feedback
- Output ordering
- `busy` behavior
- `output_valid` generation

A representative test sequence was used to compare the hardware output against expected FFT behavior.

## 14. RTL Analysis

The design has been elaborated in Vivado 2025.1 and inspected at the RTL level.

The major architecture consists of:

```text
FFT32_Top_SingleBank
        │
        ├── Register Bank
        │
        ├── Stage1_DIF
        │     ├── Butterfly 0
        │     ├── Butterfly 1
        │     ├── ...
        │     └── Butterfly 15
        │
        └── Twiddle Memory
```

RTL schematics were generated for the major modules and the complete top-level design.

## 15. Synthesis and Resource Analysis

The current design has been synthesized using:

```text
Vivado 2025.1
Target Device: xc7a35tcpg236-1
```

### Initial Synthesis Results

| Resource | Used | Available | Utilization |
|---|---:|---:|---:|
| Slice LUTs | 38,325 | 20,800 | 184.25% |
| Slice Registers | 2,101 | 41,600 | 5.05% |
| DSP48E1 | 48 | 90 | 53.33% |
| Block RAM | 0 | 50 | 0% |
| BUFG | 1 | 32 | 3.13% |
| Bonded IOB | 4,102 | 106 | 3869.81% |

These results represent the **baseline resource characterization** of the current architecture.

The high LUT utilization is associated primarily with the parallel 16-butterfly datapath and fixed-point arithmetic.

The large I/O utilization results from the current 1024-bit real and 1024-bit imaginary input/output interfaces.

No architecture optimization is being performed at this stage.

## 16. Timing and Implementation Analysis

The next phase of the project is focused on **timing characterization of the existing architecture**.

### Planned Flow

```text
RTL Design
    ↓
Functional Verification        ✓
    ↓
RTL Elaboration                ✓
    ↓
RTL Schematic Analysis         ✓
    ↓
Synthesis                      ✓
    ↓
Resource Analysis              ✓
    ↓
Timing Constraints             → Next
    ↓
Post-Synthesis Timing Analysis
    ↓
Critical Path Analysis
    ↓
Implementation / Place & Route
    ↓
Post-Implementation Timing
    ↓
Final Hardware Characterization
```

The timing analysis will focus on:

- Clock constraint definition
- Maximum achievable clock frequency
- Setup timing
- Hold timing
- Worst negative slack
- Total negative slack
- Critical paths
- Register-to-register delays
- Combinational delay through the FFT datapath

Implementation analysis will then be used to evaluate the placed-and-routed design and its physical timing behavior.

**Optimization is intentionally deferred until the baseline timing and implementation characteristics have been established.**

## 17. Current Project Status

### RTL Development

- [x] 32-point Radix-2 DIF architecture
- [x] 16 parallel butterfly datapath
- [x] Single-bank iterative architecture
- [x] 32-word register bank
- [x] Q16.16 fixed-point arithmetic
- [x] Complex multiplication
- [x] Special twiddle-factor handling
- [x] Twiddle-factor memory
- [x] Stage control
- [x] Natural-order output mapping

### Verification and RTL Analysis

- [x] Functional RTL simulation
- [x] RTL elaboration
- [x] RTL schematic analysis
- [x] Output verification

### FPGA Analysis

- [x] Synthesis
- [x] Resource utilization analysis
- [ ] Timing constraints
- [ ] Post-synthesis timing analysis
- [ ] Critical-path analysis
- [ ] Implementation
- [ ] Post-implementation timing analysis

### Optimization

- [ ] Architecture optimization

Optimization is intentionally planned only after baseline timing and implementation characterization.

## 18. Repository Structure

```text
FFT/
├── .gitignore
├── README.md
├── reports/
├── rtl/
│   ├── Butterfly.v
│   ├── FFT_TOP.v
│   ├── Memory Bank.v
│   ├── Stage.v
│   └── Twiddle_Memory.v
└── schematics/
    ├── schematicBF.pdf
    ├── schematicBank.pdf
    ├── schematicStage.pdf
    ├── schematicTop.pdf
    └── schematicTwiddleMem.pdf
```

## 19. Tools and Technologies

- **HDL:** Verilog-2001
- **FPGA Tool:** AMD/Xilinx Vivado 2025.1
- **Target FPGA Family:** Artix-7
- **Target Device:** `xc7a35tcpg236-1`
- **Version Control:** Git / GitHub

## 20. Project Flow

```text
FFT Algorithm
      ↓
Radix-2 DIF Decomposition
      ↓
Hardware Architecture
      ↓
Fixed-Point Datapath
      ↓
Verilog RTL
      ↓
Functional Verification
      ↓
RTL Elaboration
      ↓
RTL Schematic
      ↓
Synthesis
      ↓
Resource Characterization
      ↓
Timing Analysis
      ↓
Implementation
      ↓
Post-Implementation Characterization
```

The objective is to understand the relationship between the FFT algorithm, hardware architecture, fixed-point arithmetic, datapath structure, FPGA resources, and timing behavior.

## Author

**Vikrant Singh**  
B.Tech Electrical Engineering  
Indian Institute of Technology Mandi

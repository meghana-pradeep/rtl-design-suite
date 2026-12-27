# Verilog RTL Design Suite

A collection of synthesizable Verilog RTL modules — an ALU, an up/down
counter, a universal shift register, Moore and Mealy finite state machines,
and a PWM generator — each paired with a **self-checking testbench** that
verifies the design and prints a PASS/FAIL summary with its check count.

## Overview

These are the fundamental building blocks of digital design, written in
clean, parameterized, synthesizable Verilog-2005:

- Combinational logic with status flags (ALU)
- Sequential logic with synchronous reset, enable and load (counter,
  shift register, PWM)
- Finite state machines in both styles — Moore and Mealy — implementing
  the *same* specification (overlapping `1011` sequence detection) so the
  two styles can be compared directly

Every testbench is self-checking: it computes the expected behaviour
independently (a golden model for the ALU, expected sequences for the
sequential modules), compares it against the DUT on every check, reports
any mismatch with the stimulus that caused it, and exits with a non-zero
status on failure — so `make test` fails loudly if anything breaks.

## Module Catalogue

| Module | File | Description | Parameters |
|---|---|---|---|
| `alu` | [`rtl/alu.v`](rtl/alu.v) | Combinational ALU: ADD, SUB, AND, OR, XOR, NOT, SHL, SHR (by 1), signed SLT compare; zero / negative / carry / overflow flags plus unsigned eq/gt/lt outputs | `WIDTH=8` (≥ 2) |
| `up_down_counter` | [`rtl/up_down_counter.v`](rtl/up_down_counter.v) | Binary up/down counter with synchronous reset, enable, parallel load (priority: reset > load > enable > hold), wrap-around, and a combinational `terminal_count` output | `WIDTH=8` |
| `universal_shift_register` | [`rtl/universal_shift_register.v`](rtl/universal_shift_register.v) | Hold / shift-right / shift-left / parallel-load modes; covers SISO, SIPO, PISO and PIPO configurations in one register, with serial outputs at both ends | `WIDTH=8` (≥ 2) |
| `seq_detector_moore` | [`rtl/seq_detector_moore.v`](rtl/seq_detector_moore.v) | Overlapping Moore FSM detecting `1011`; 5 states, output depends on state only | — |
| `seq_detector_mealy` | [`rtl/seq_detector_mealy.v`](rtl/seq_detector_mealy.v) | Overlapping Mealy FSM detecting `1011`; 4 states, output depends on state **and** input | — |
| `pwm_generator` | [`rtl/pwm_generator.v`](rtl/pwm_generator.v) | Bonus module: counter-based PWM with programmable period and duty (duty/period), enable freeze, safe handling of period = 0 | `WIDTH=8` |

Testbenches live in [`tb/`](tb/), one per module (`tb_<module>.v`).

### ALU opcode map

| Opcode | Operation | Opcode | Operation |
|---|---|---|---|
| `0000` | ADD | `0101` | NOT (A) |
| `0001` | SUB | `0110` | SHL (A << 1, logical) |
| `0010` | AND | `0111` | SHR (A >> 1, logical) |
| `0011` | OR | `1000` | SLT (signed A < B ? 1 : 0) |
| `0100` | XOR | others | result = 0 |

Flag conventions: `carry` is the carry-out for ADD, "no borrow"
(A ≥ B unsigned) for SUB, and the bit shifted out for SHL/SHR;
`overflow` is signed overflow for ADD/SUB and 0 otherwise.

### Shift register modes

| Mode | Behaviour |
|---|---|
| `00` | Hold |
| `01` | Shift right (`serial_in_r` enters at MSB) |
| `10` | Shift left (`serial_in_l` enters at LSB) |
| `11` | Parallel load |

SISO = shift mode + serial output, SIPO = shift mode + parallel `q`,
PISO = load then shift out, PIPO = load + read `q`. The testbench
exercises all four configurations explicitly.

## Design Notes: Moore vs Mealy

Both detectors recognise the overlapping pattern `1011` (so `1011011`
is detected twice). States track the longest suffix of the input seen so
far that is also a prefix of `1011`, which is what makes overlap and
fallback (e.g. `1010…` falling back to the prefix `10`) work correctly.

| Aspect | Moore (`seq_detector_moore`) | Mealy (`seq_detector_mealy`) |
|---|---|---|
| Output depends on | Current state only | Current state **and** current input |
| States needed | 5 (includes a dedicated "detected" state S4) | 4 (detection is signalled on the S3 —1→ transition) |
| When `detected` rises | After the clock edge that samples the final `1`; high for exactly one full cycle | Combinationally, in the same cycle the final `1` is presented — one cycle earlier |
| Output stability | Registered through the state: glitch-free, changes only after a clock edge | Follows `din` mid-cycle; can glitch if `din` does |
| Typical use | When downstream logic needs a clean, synchronous pulse | When the earliest possible response matters and the consumer can tolerate a combinational output |

The testbenches make the timing difference concrete: the Moore bench
checks `detected` *after* each rising edge, while the Mealy bench checks
it *before* the edge that samples the final bit — and additionally
verifies that toggling `din` mid-cycle toggles the Mealy output with no
clock edge at all.

Other conventions used throughout: synchronous active-high resets,
non-blocking assignments in sequential always blocks, complete
combinational always blocks with defaults (no inferred latches), and
inputs driven on the falling edge in testbenches to avoid race
conditions with the DUT's rising-edge sampling.

## How to Run

Requirements: [Icarus Verilog](http://iverilog.icarus.com/)
(`iverilog` + `vvp`) and `make`.

```sh
# Install on Debian/Ubuntu if needed:
sudo apt-get install -y iverilog

# Run every testbench:
make test

# Or without make:
./run_tests.sh

# Run a single testbench:
make test-alu        # also: test-counter, test-shift,
                     #       test-moore, test-mealy, test-pwm

make clean           # remove build/
```

The RTL is plain Verilog-2005 and also compiles in other simulators
(e.g. ModelSim/Questa, Vivado Simulator) — compile the file in `rtl/`
together with its matching testbench in `tb/` and run the testbench as
the top level.

## Verification Results

All testbenches pass with Icarus Verilog 12.0 (`iverilog -g2005 -Wall`,
no warnings):

| Testbench | Checks | Result | What it covers |
|---|---:|---|---|
| `tb_alu` | 1025 | PASS | Directed corner cases (carry, borrow, signed overflow, shifts, SLT sign handling) + 1000 randomized vectors against a golden model, all flags checked |
| `tb_up_down_counter` | 39 | PASS | Reset, up/down counting, enable hold, load priority, wrap-around both ways, `terminal_count` |
| `tb_universal_shift_register` | 47 | PASS | All four modes; SISO, SIPO, PISO, PIPO configurations; hold and reset priority |
| `tb_seq_detector_moore` | 52 | PASS | Exact, overlapping and back-to-back matches, fallback, repeated leading 1s, mid-pattern reset (8 detections) |
| `tb_seq_detector_mealy` | 62 | PASS | Same streams checked pre-edge, plus mid-cycle output-follows-input behaviour (9 detections) |
| `tb_pwm_generator` | 11 | PASS | Measured high-cycle counts at 25% / 50% / 0% / 100% duty, period = 0, enable freeze |
| **Total** | **1236** | **ALL PASS** | |

Sample output:

```
=== tb_alu ===
PASS: tb_alu (1025 checks, 0 errors)
=== tb_up_down_counter ===
PASS: tb_up_down_counter (39 checks, 0 errors)
=== tb_universal_shift_register ===
PASS: tb_universal_shift_register (47 checks, 0 errors)
=== tb_seq_detector_moore ===
PASS: tb_seq_detector_moore (52 checks, 0 errors, 8 detections)
=== tb_seq_detector_mealy ===
PASS: tb_seq_detector_mealy (62 checks, 0 errors, 9 detections)
=== tb_pwm_generator ===
PASS: tb_pwm_generator (11 checks, 0 errors)
RESULT: ALL TESTBENCHES PASSED
```

## Repository Structure

```
rtl-design-suite/
├── rtl/                              # synthesizable design modules
│   ├── alu.v
│   ├── up_down_counter.v
│   ├── universal_shift_register.v
│   ├── seq_detector_moore.v
│   ├── seq_detector_mealy.v
│   └── pwm_generator.v
├── tb/                               # self-checking testbenches
│   ├── tb_alu.v
│   ├── tb_up_down_counter.v
│   ├── tb_universal_shift_register.v
│   ├── tb_seq_detector_moore.v
│   ├── tb_seq_detector_mealy.v
│   └── tb_pwm_generator.v
├── Makefile                          # make test / make test-<name>
├── run_tests.sh                      # same, without make
├── LICENSE                           # MIT
└── README.md
```

## Tech Stack

- **Language:** Verilog-2005 (synthesizable subset for the RTL)
- **Simulation / verification:** Icarus Verilog (`iverilog` + `vvp`),
  self-checking testbenches with golden-model and directed + randomized
  stimulus
- **Build:** GNU Make / Bash

## Author

**Meghana Pradeep** — B.E. Electronics and Communication Engineering.
Interested in digital VLSI, RTL design and embedded systems.

## License

[MIT](LICENSE) © Meghana Pradeep

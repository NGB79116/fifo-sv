# Synchronous FIFO — SystemVerilog

A parameterized synchronous FIFO (First-In First-Out) buffer implemented in SystemVerilog, with a structured testbench covering 7 test cases.

---

## Block Diagram

```
          ┌─────────────────────────────────┐
 wr_en ──►│                                 ├──► full
wr_data──►│         FIFO (16x8)             ├──► empty
          │                                 ├──► count[4:0]
 rd_en ──►│      Circular Buffer            │
          │      wr_ptr / rd_ptr            ├──► rd_data
    clk──►│                                 │
  rst_n──►│                                 │
          └─────────────────────────────────┘
```

---

## Features

- Parameterizable depth and width (`DEPTH`, `WIDTH`)
- Synchronous reset (active-low `rst_n`)
- `full` and `empty` status flags
- `count` output — number of valid entries
- Safe overflow and underflow handling (ignores bad operations)
- Registered read output (1-cycle latency)
- Built-in SVA assertions for overflow, underflow, and count bounds
- 7-test structured testbench with pass/fail reporting

---

## Parameters

| Parameter | Default | Description |
|-----------|---------|-------------|
| `DEPTH`   | 16      | Number of entries in the FIFO |
| `WIDTH`   | 8       | Bit width of each entry |

---

## Port List

| Port       | Direction | Width              | Description              |
|------------|-----------|--------------------|--------------------------|
| `clk`      | input     | 1                  | Clock (rising edge)      |
| `rst_n`    | input     | 1                  | Active-low sync reset    |
| `wr_en`    | input     | 1                  | Write enable             |
| `wr_data`  | input     | WIDTH              | Data to write            |
| `rd_en`    | input     | 1                  | Read enable              |
| `rd_data`  | output    | WIDTH              | Data read out            |
| `full`     | output    | 1                  | FIFO is full             |
| `empty`    | output    | 1                  | FIFO is empty            |
| `count`    | output    | $clog2(DEPTH)+1    | Current entry count      |

---

## Test Cases

| # | Test | What It Checks |
|---|------|----------------|
| 1 | Reset behavior | `empty=1`, `full=0`, `count=0` after reset |
| 2 | Basic write/read | FIFO order preserved (FIFO, not LIFO) |
| 3 | Fill to full | `full` flag asserts, overflow blocked |
| 4 | Drain to empty | `empty` flag asserts, underflow blocked |
| 5 | Simultaneous R/W | Count stable during concurrent read+write |
| 6 | Reset mid-operation | State fully clears on reset |
| 7 | Randomized stimulus | 100 random ops, all data integrity checks |

---

## How to Simulate

### Using Icarus Verilog (free, open-source)

```bash
# Compile
iverilog -g2012 -o fifo_sim rtl/fifo.sv tb/fifo_tb.sv

# Run
vvp fifo_sim

# View waveform (optional)
gtkwave fifo_tb.vcd
```

### Using EDA Playground (browser, no install)

1. Go to [edaplayground.com](https://edaplayground.com)
2. Paste `fifo.sv` into the **Design** pane
3. Paste `fifo_tb.sv` into the **Testbench** pane
4. Select **Icarus Verilog 12** as the simulator
5. Check **Open EPWave after run**
6. Click **Run**

---

## Expected Output

```
========================================
  FIFO Testbench  (DEPTH=16, WIDTH=8)
========================================

--- TEST 1: Reset Behavior ---
  [PASS] empty=1 after reset
  [PASS] full=0 after reset
  [PASS] count=0 after reset

--- TEST 2: Basic Write then Read ---
  [PASS] rd_data=0xaa  expected=0xaa
  [PASS] rd_data=0xbb  expected=0xbb
  [PASS] rd_data=0xcc  expected=0xcc
  [PASS] empty=1 after draining
...
========================================
  RESULTS: XX PASSED  |  0 FAILED
========================================
  ** ALL TESTS PASSED **
========================================
```

---

## Project Structure

```
fifo_sv/
├── rtl/
│   └── fifo.sv          # RTL design (synthesizable)
├── tb/
│   └── fifo_tb.sv       # Testbench (simulation only)
└── README.md
```

---

## What's Next

- [ ] Add constrained-random class-based testbench
- [ ] Add functional covergroups (full, empty, normal states)
- [ ] Upgrade to asynchronous FIFO (dual clock, Gray code pointers)
- [ ] Add UVM driver/monitor/scoreboard

---

## Tools Used

- Language: SystemVerilog (IEEE 1800-2012)
- Simulator: Icarus Verilog / EDA Playground
- Waveform viewer: GTKWave

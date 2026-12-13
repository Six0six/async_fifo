# Asynchronous FIFO — RTL to GDSII (SkyWater 130nm)

![Verilog](https://img.shields.io/badge/HDL-Verilog-blue)
![PDK](https://img.shields.io/badge/PDK-SkyWater%20130nm%20(sky130A)-orange)
![Flow](https://img.shields.io/badge/Flow-OpenLane%202-purple)
![Signoff](https://img.shields.io/badge/DRC%20%7C%20LVS%20%7C%20Antenna-0%20Errors-brightgreen)

A parameterized, dual-clock **Asynchronous FIFO** designed from scratch in modular Verilog HDL, functionally verified across unrelated clock domains (`100 MHz` write / `35.7 MHz` read) using Icarus Verilog, and hardened through the full RTL-to-GDSII physical design flow with **OpenLane 2** on the **SkyWater 130nm (`sky130A`) PDK**.

---

## RTL-to-GDSII Physical Design Results

![Asynchronous FIFO SkyWater 130nm GDSII Layout](images/layout.png)

### Physical Implementation & Multi-Corner Signoff Summary

| Metric | Value | Notes / Corner |
| :--- | :--- | :--- |
| **Target PDK** | SkyWater 130nm (`sky130A`) | Standard-cell ASIC flow |
| **EDA Toolchain** | OpenLane 2 (Yosys, OpenROAD, Magic, Netgen, KLayout) | Dockerized RTL-to-GDSII |
| **Clock Domains** | `wr_clk`: `10.0 ns` (`100 MHz`) / `rd_clk`: `28.0 ns` (`35.7 MHz`) | Asynchronous clock groups |
| **Core Area** | $8,092.76\ \mu\text{m}^2$ | Compact routed macro |
| **Standard-Cell Count** | `413` | Register-based 8x8-bit FIFO + dual 2-FF synchronizers |
| **Typical Setup / Hold Slack** | `+6.81 ns` / `+0.343 ns` | `nom_tt_025C_1v80` |
| **Worst Setup Slack (WNS)** | `+5.49 ns` | `max_ss_100C_1v60` (slow, $100^\circ\text{C}$, `1.60 V`) |
| **Worst Hold Slack (WNS)** | `+0.214 ns` | `min_ff_n40C_1v95` (fast, $-40^\circ\text{C}$, `1.95 V`) |
| **Magic DRC Violations** | `0` | Clean manufacturing rules |
| **Netgen LVS Violations** | `0` | Clean layout-vs-schematic match |
| **Antenna Violations** | `0` | Clean plasma-induced gate oxide check |

---

## Architecture

The design safely transfers data between independent write (`wr_clk`) and read (`rd_clk`) clock domains without metastability corruption, overflow, or underflow.

* **Parameterized Depth & Width:** Configured by default as an 8-word by 8-bit buffer (`DATA_WIDTH = 8`, `ADDR_WIDTH = 3`) using `ADDR_WIDTH + 1` (4-bit) pointers to track wrap-around laps.
* **Gray-Code Pointer Encoding:** Binary write and read counters convert to Gray code (`bin ^ (bin >> 1)`) before crossing clock boundaries so only a single bit toggles per increment, eliminating multi-bit synchronization skew.
* **2-Stage Flip-Flop Synchronizers:** Separate write-to-read (`u_sync_w2r`) and read-to-write (`u_sync_r2w`) synchronizers resolve metastability prior to pointer comparisons.
* **Lookahead Flag Logic:**
  * **Empty (`rd_clk` domain):** `rd_empty` asserts on the registered comparison `rgray_next == rq2_wptr`.
  * **Full (`wr_clk` domain):** `wr_full` asserts when the top two MSBs of the next write Gray pointer are inverted relative to the synchronized read pointer while the remaining lower bits match (`wgray_next == {~wq2_rptr[3:2], wq2_rptr[1:0]}`).

### Module Hierarchy

| File | Description |
| :--- | :--- |
| `async_fifo.v` | Top-level structural wrapper instantiating memory, pointer controllers, and CDC synchronizers |
| `fifo_mem.v` | Dual-port register array with synchronous write (`wr_en && !wr_full`) and zero-latency combinational read |
| `wptr_full.v` | Write-domain binary/Gray pointer generation and registered `wr_full` flag logic |
| `rptr_empty.v` | Read-domain binary/Gray pointer generation and registered `rd_empty` flag logic |
| `sync_2ff.v` | Parameterized 2-stage flip-flop synchronizer for asynchronous Gray-pointer crossings |

---

## Functional Verification

Verified with `tb_async_fifo.v` in **Icarus Verilog (`iverilog` / `vvp`)** using non-integer-multiple clocks (`10 ns` write period vs. `28 ns` read period) so clock edges continuously drift past each other across the simulation.

* **Reset & Initialization:** Confirms pointers initialize to `0`, `wr_full = 0`, and `rd_empty = 1`.
* **Burst Write & Full Lock:** Drives 10 consecutive write attempts (`0xA0`–`0xA9`) into the 8-entry FIFO; verifies `0xA0`–`0xA7` write cleanly while `wr_full` asserts on the 8th write and blocks `0xA8` and `0xA9`.
* **CDC Pointer Synchronization:** Confirms Gray-encoded `wptr` (`0 -> 1 -> 3 -> 2 -> 6 -> 7 -> 5 -> 4 -> C`) propagates cleanly across `u_sync_w2r` into `rq2_wptr` after two `rd_clk` cycles.
* **Burst Read & Empty Lock:** Drives 10 consecutive read attempts; verifies strict FIFO ordering (`0xA0`–`0xA7`) and confirms `rd_empty` asserts on the 8th read to block underflow.

![Asynchronous FIFO Simulation Waveform](fifo_waveform.png)

---

## Synthesis & Physical Flow

The RTL is synthesized via **Yosys** and placed, clock-tree synthesized, routed, and signed off in **OpenLane 2** using dedicated multi-clock timing constraints (`async_fifo.sdc`):

* Defines `wr_clk` (`10.0 ns`) and `rd_clk` (`28.0 ns`) with explicit I/O delays per domain.
* Declares `set_clock_groups -asynchronous` between `wr_clk` and `rd_clk` so OpenSTA validates intra-domain setup and hold timing across `tt`, `ss`, and `ff` PVT corners without flagging false synchronous violations across the `sync_2ff` boundaries.

---

## Setup & Usage

### Repository Structure

```text
async_fifo/
├── async_fifo.v        # Top-level module
├── fifo_mem.v          # Dual-port register memory
├── wptr_full.v         # Write pointer & full flag logic
├── rptr_empty.v        # Read pointer & empty flag logic
├── sync_2ff.v          # 2-FF CDC synchronizer
├── tb_async_fifo.v     # Dual-clock testbench
├── async_fifo.sdc      # Multi-clock STA constraints
├── config.json         # OpenLane 2 configuration
├── images/
│   ├── layout.png      # Sky130 GDSII layout render
│   └── waveform.png    # GTKWave CDC simulation capture
└── README.md
```

### 1. Run RTL Simulation

```bash
iverilog -Wall -o sim.out tb_async_fifo.v sync_2ff.v fifo_mem.v rptr_empty.v wptr_full.v async_fifo.v
vvp sim.out
gtkwave async_fifo.vcd
```

### 2. Run OpenLane 2 RTL-to-GDSII Flow

```bash
docker run --rm \
  -v "$(pwd):/work" \
  -v "$HOME/.volare:/root/.volare" \
  -w /work \
  -e QT_QPA_PLATFORM=offscreen \
  ghcr.io/efabless/openlane2:2.4.0.dev1 \
  openlane config.json
```
# fusion-soc

Integration of the [**VITRA-CGRA**](https://github.com/MIONkb/VITRA-CGRA) accelerator into the **Cheshire** (CVA6) RISC-V SoC,
targeting an eventual ASIC tape-out.

This is a **wrapper repository**. Rather than forking Cheshire, it *depends on* Cheshire
(and, later, VITRA-CGRA) through the [Bender](https://github.com/pulp-platform/bender)
dependency manager. Your integration lives in this repo's own small set of files;
Cheshire and its ~27 sub-IPs are fetched automatically at a pinned commit. This keeps the
integration cleanly separable, reproducible, and small.

**Current state:** the external AXI subordinate port is wired to a **dummy `axi_sim_mem`**
(a simulation-only RAM) so the CPU<->accelerator path can be brought up and verified in
isolation. The real VITRA-CGRA replaces this dummy in a later stage.

---

## What's in the design

`hw/fusion_soc.sv` is the top-level module. It:

- instantiates Cheshire's `cheshire_soc`,
- configures **one external AXI subordinate port**, mapped to the address window
  **`0x2000_0000`-`0x4000_0000`**,
- generates all the AXI/register interface types from the Cheshire config via the
  `CHESHIRE_TYPEDEF_ALL` macro,
- and connects that external port to a dummy `axi_sim_mem` (to be replaced by the CGRA).

From software running on the CPU, the accelerator therefore appears as a region of memory:
writes push data/config in, reads pull results back - all over the one external AXI port.

---

## Prerequisites

- **Bender** >= 0.32 on your `PATH` (dependency manager).
- **QuestaSim** (`vsim`) - the RTL simulator used by the build.
- **RISC-V toolchain** (`riscv64-unknown-elf-gcc`) - for building test software.
- **Python environment with Cheshire's generator dependencies** (notably `pyyaml`).
  Cheshire's hardware build runs Python generators (iDMA, register files); the simplest
  way to satisfy this is to activate the Python environment created when Cheshire itself
  was built.
- **Network access** on first build, to fetch dependencies and two vendor simulation
  models.

---

## Quick start

```bash
# 1. Activate the Python environment that has Cheshire's generator deps (e.g. pyyaml).
source <path-to-cheshire>/.venv/bin/activate

# 2. Fetch the pinned dependency tree (Cheshire + its sub-IPs) into .bender/.
bender checkout

# 3. Build everything and elaborate the design in one step.
make sim
```

`make sim` runs the full flow - builds Cheshire's prerequisites, generates the compile
script, and elaborates the integrated design in QuestaSim. A clean run ends with
`Errors: 0`.

---

## Makefile targets

| Target | What it does |
| --- | --- |
| `make chs-deps` | Runs Cheshire's `chs-hw-all`: generates Cheshire's RTL (iDMA, register files, bootrom) and fetches the two vendor sim models (`s25fs512s.v`, `24FC1025.v`). Needed once, and again if the Cheshire pin changes. |
| `make compile` | Runs `chs-deps`, then generates the QuestaSim compile script `compile_fusion.tcl` for the integrated design (Cheshire + `hw/fusion_soc.sv` + dummy). |
| `make sim` | Runs `compile`, then elaborates the design in QuestaSim. This is the main entry point. |
| `make clean` | Removes the generated compile script. |

Typical usage is just `make sim`. Use `make compile` when you only want to (re)generate
the compile script - for example after editing `hw/fusion_soc.sv` - without launching the
simulator.

---

## How the build works (notes)

A few decisions are baked into the Makefile so the design compiles cleanly:

- **CVA6 configuration.** Compile-script generation passes
  `-t cv64a6_imafdchsclic_sv39 -t cva6` to Bender. These select CVA6's configuration
  package; without them, `cva6_config_pkg` is undefined and compilation fails.
- **Cheshire's own testbench is excluded.** Cheshire gates its verification files
  (`vip_cheshire_soc.sv`, `fixture_cheshire_soc.sv`, `tb_cheshire_soc.sv`,
  `tb_cheshire_pkg.sv`) behind a simulation target that `bender script vsim` activates
  automatically. This repo provides its own testbench, so those files are filtered out of
  the generated compile script.
- **Direct typedef dependencies.** `hw/fusion_soc.sv` uses `CHESHIRE_TYPEDEF_ALL`, whose
  expansion includes `axi`, `apb`, `register_interface`, and `common_cells` typedef
  headers. `Bender.yml` therefore declares those four as direct dependencies (in addition
  to `cheshire`) so their include directories are on this package's compile line.

---

## Dependency management

- `Bender.yml` declares the direct dependencies (`cheshire`, pinned by commit, plus the
  four typedef IPs above).
- `Bender.lock` freezes the fully-resolved dependency tree so every checkout builds
  identically. **Do not hand-edit it.**
- If Bender ever prompts to resolve a version conflict, choose the option that keeps the
  version already recorded in the lock file.

---

## Repository layout

```
fusion-soc/
|-- Bender.yml           # direct dependencies (pinned Cheshire + typedef IPs)
|-- Bender.lock          # frozen resolved dependency tree (do not hand-edit)
|-- Makefile             # chs-deps / compile / sim / clean
|-- hw/
|   `-- fusion_soc.sv    # top: cheshire_soc + external AXI port + dummy axi_sim_mem
|-- sw/tests/            # C test programs (added with the simulation bring-up)
|-- target/sim/          # simulation working area
`-- notes/               # engineering log
```

---

## VITRA-CGRA interface (reference)

For when the real accelerator replaces the dummy on the external port:

- **AXI (data / config arrays):** 128-bit data, 19-bit address, 6-bit ID.
- **AXI-Lite (config registers):** 32-bit data, 10-bit address.
- **Register map:** `cfg_base=0x0`, `cfg_num=0x4`, `cfg_en_tile=0x8`, `cfg_en=0xC`,
  `exe_iob_ens=0x10`, `exe_tile_ens=0x14`, `exe_start=0x18` (start), `exe_done=0x1C` (poll).
- **Driver sequence:** apply -> config -> copy inputs in -> start -> poll done -> copy results out.
- **Address window in this SoC:** `0x2000_0000`-`0x4000_0000`.

---

*Status: dependency and build flow complete; the integrated design (Cheshire + CVA6 +
`fusion_soc.sv` + dummy) elaborates cleanly via `make sim`. A dedicated testbench and a C
test that exercises the external AXI port are the next addition.*

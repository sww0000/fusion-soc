# fusion-soc

Integration of the VITRA-CGRA accelerator into the Cheshire (CVA6) RISC-V SoC,
toward ASIC tape-out. **Wrapper repo**: depends on Cheshire + VITRA-CGRA via Bender
(not a fork), keeping the integration cleanly separable.

## Status
- [ ] Bender.yml: depend on cheshire (pinned) + CGRA
- [ ] hw/fusion_soc.sv: top instantiating cheshire_soc + external AXI subordinate
- [ ] target/sim: simulate the integrated top
- [ ] sw/tests/cgra_gemm.c: C driver running a kernel on the CGRA
- [ ] bit-exact verification vs golden case

## CGRA interface (from Stage 2, verified)
- AXI-full: 128-bit data, 19-bit addr, 6-bit ID (data/config arrays)
- AXI-Lite: 32-bit data, 10-bit addr (config registers)
- Register map: cfg_base=0x0, cfg_num=0x4, cfg_en_tile=0x8, cfg_en=0xC,
  exe_iob_ens=0x10, exe_tile_ens=0x14, exe_start=0x18 (GO), exe_done=0x1C (poll)
- Protocol: apply -> config -> memcpyH2D -> execution_start -> memcpyD2H -> sync
- Golden case (IntVecAdd) vec c = [19 12 27 22 21 22 17 32 51 49 48 42 47 23 43 16 41 26 31 33]

## CGRA sim reproduction note
Requires conda-forge Verilator 5.044 (build h10c590a_0). From-source 5.044 hangs.

## Build
TODO once Bender.yml + top are in place.

# fusion-soc build system
# Pull in Cheshire's build targets (available as chs-*)
CHS_ROOT ?= $(shell bender path cheshire)
include $(CHS_ROOT)/cheshire.mk

# Build all of Cheshire's prerequisites (sim models, reg files, bootrom)
.PHONY: chs-deps
chs-deps: chs-hw-all

# Generate the Questa compile script for our integrated design
.PHONY: compile
compile: chs-deps
	bender script vsim -t rtl -t cv64a6_imafdchsclic_sv39 -t cva6 | \
	grep -v "vip_cheshire_soc\|fixture_cheshire_soc\|tb_cheshire_soc\|tb_cheshire_pkg" > compile_fusion.tcl

#runs simulation in target/sim
.PHONY: sim
sim: compile
	cd target/sim && vsim -c -do "source ../../compile_fusion.tcl; quit"
	

#cleans up the build
.PHONY: clean
clean:
	rm -f compile_fusion.tcl
	rm -rf work target/sim/work
	rm -f target/sim/transcript target/sim/elab.log






SHELL=/bin/bash -o pipefail
.SHELLFLAGS += -e

PKG_SRCS  := $(PWD)/../pkg/types.sv
HDL_SRCS  := $(shell find $(PWD)/../hdl -name '*.sv')
COMM_HVL  := $(shell find $(PWD)/../hvl/common                -name '*.sv' -o -name '*.v' -o -name '*.o' -o -name '*.so')
VCS_HVL   := $(COMM_HVL) $(shell find $(PWD)/../hvl/vcs/cpu   -name '*.sv' -o -name '*.v' -o -name '*.o' -o -name '*.so')
VER_HVL   := $(COMM_HVL) $(shell find $(PWD)/../hvl/verilator -name '*.sv' -o -name '*.v' -o -name '*.o' -o -name '*.so' -o -name '*.cpp')
SRAM_SRCS := $(shell find $(PWD)/../sram/output -name '*.v')
HDRS      := $(shell find $(PWD)/../hvl -name '*.svh') $(PWD)/../hvl/common/rvfi_reference.json
DW_IP     := $(shell python3 $(PWD)/../bin/get_options.py dw_ip)
VCS_SRCS  := $(PKG_SRCS) $(HDL_SRCS) $(VCS_HVL) $(SRAM_SRCS) $(DW_IP)
VER_SRCS  := $(PKG_SRCS) $(HDL_SRCS) $(VER_HVL) $(SRAM_SRCS) $(DW_IP)

TIMEOUT   ?= 10000000

ECE411_NO_FLOAT = $(shell python3 $(PWD)/../bin/get_options.py no_float)

export VCS_ARCH_OVERRIDE=linux
COMMON_FLAGS = +incdir+$(PWD)/../hvl/common  $(ECE411_NO_FLOAT) +define+DW_SUPPRESS_WARN +incdir+$(DW)/sim_ver
VCS_FLAGS    = $(COMMON_FLAGS) +incdir+$(PWD)/../hvl/vcs -licqueue -full64 -lca -sverilog -timescale=1ps/1ps -debug_acc+all -kdb -suppress=LCA_FEATURES_ENABLED -msg_config=../vcs_warn.config -xprop=../xprop.config -xprop=flowctrl -assert svaext
VER_FLAGS    = $(COMMON_FLAGS) +incdir+$(PWD)/../hvl/verilator -Wall --timescale 1ps/1ps -Mdir build -O3 -CFLAGS "-Ofast -march=native" --x-assign fast --x-initial fast --noassert --cc --exe ../verilator_warn.vlt --trace-fst --trace-structs --trace-max-array 1048576 --trace-max-width 1048576 --Wno-UNOPTFLAT +define+ECE411_VERILATOR

vcs/top_tb: $(VCS_SRCS) $(HDRS)
	mkdir -p vcs
	python3 check_sus.py
	python3 ../bin/rvfi_reference.py 8 $(ECE411_NO_FLOAT)
	cd vcs && vcs $(VCS_SRCS) $(VCS_FLAGS) -l compile.log -top top_tb -o top_tb
	bash check_compile_error.sh

.PHONY: run_vcs_top_tb
run_vcs_top_tb: vcs/top_tb $(PROG)
	mkdir -p spike
	python3 ../bin/generate_memory_file.py -32 $(PROG)
	rm -f vcs/dump.fsdb
	python3 $(PWD)/../bin/get_options.py clock
	python3 $(PWD)/../bin/get_options.py bmem_x
	cd vcs && ./top_tb -l simulation.log -exitstatus -suppress=ASLR_DETECTED_INFO \
		+TIMEOUT_ECE411=$(TIMEOUT) \
		+CLOCK_PERIOD_PS_ECE411=$(shell python3 $(PWD)/../bin/get_options.py clock) \
		+BRAM_0_ON_X_ECE411=$(shell python3 $(PWD)/../bin/get_options.py bmem_x) \
		+MEMLST_ECE411="$(PWD)/bin/memory_32.lst" \
		+ELF_ECE411="$(PWD)/bin/spike_dpi.elf"

verilator/build/Vtop_tb: $(VER_SRCS) $(HDRS)
	mkdir -p verilator/build
	python3 check_sus.py
	python3 ../bin/rvfi_reference.py 8 $(ECE411_NO_FLOAT)
	cd verilator ;\
	verilator $(VER_FLAGS) $(VER_SRCS) --top-module top_tb |& tee build/compile.log
	cd verilator/build ;\
	$(MAKE) --jobs=$(shell echo $(shell nproc)-2 | bc) -f Vtop_tb.mk |& tee -a compile.log

.PHONY: run_verilator_top_tb
run_verilator_top_tb: verilator/build/Vtop_tb $(PROG)
	mkdir -p spike
	find ./verilator -maxdepth 1 -type f -delete
	python3 ../bin/generate_memory_file.py -32 $(PROG)
	python3 $(PWD)/../bin/get_options.py clock
	python3 $(PWD)/../bin/get_options.py bmem_x
	cd verilator && ./build/Vtop_tb \
		+TIMEOUT_ECE411=$(TIMEOUT) \
		+CLOCK_PERIOD_PS_ECE411=$(shell python3 $(PWD)/../bin/get_options.py clock) \
		+BRAM_0_ON_X_ECE411=$(shell python3 $(PWD)/../bin/get_options.py bmem_x) \
		+MEMLST_ECE411="$(PWD)/bin/memory_32.lst" \
		+ELF_ECE411="$(PWD)/bin/spike_dpi.elf" \
		|& tee simulation.log

.PHONY: covrep
covrep: vcs/top_tb.vdb
	cd vcs && urg -dir top_tb.vdb

.PHONY: verdi
verdi:
	mkdir -p verdi
	cd verdi && timeout $(ECE411_GUI_TIMEOUT) $(VERDI_HOME)/bin/verdi -ssf $(PWD)/vcs/dump.fsdb

.PHONY: spike
spike: $(ELF)
	mkdir -p spike
	spike --isa=$(shell python3 $(PWD)/../bin/get_options.py arch) -m0xaaaaa000:0x55556000 --log-commits $(ELF) |& tail -n +6 > spike/spike.log

.PHONY: interactive_spike
interactive_spike: $(ELF)
	spike --isa=$(shell python3 $(PWD)/../bin/get_options.py arch) -m0xaaaaa000:0x55556000 --log-commits -d $(ELF)

.PHONY: clean
clean:
	rm -rf bin vcs verdi verilator spike



#CUSTOM

#DRAM SERDES
VCS_FLAGS_DRAM    = $(COMMON_FLAGS) +incdir+$(PWD)/../hvl/vcs -licqueue -full64 -lca -sverilog -timescale=1ps/1ps -debug_acc+all -kdb -suppress=LCA_FEATURES_ENABLED -msg_config=../vcs_warn.config -xprop=../xprop_dram.config -xprop=flowctrl -assert svaext
VCS_HVL_DRAM := $(COMM_HVL) $(shell find $(PWD)/../hvl/vcs/dram \
    \( -name '*.sv' -o -name '*.v' -o -name '*.o' -o -name '*.so' \) \
    ! -name 'top_tb.sv' \
	! -name 'improved_fsm_cache_tb.sv' \
	! -name 'queue_tb.sv' \
	! -name 'mul_div_tb.sv' \
	! -name 'indexing_queue_tb.sv')
HDRS_DRAM      := $(shell find $(PWD)/../hvl -name '*.svh')
VCS_SRCS_DRAM := $(PKG_SRCS) $(HDL_SRCS) $(VCS_HVL_DRAM) $(SRAM_SRCS) $(DW_IP)

vcs/dram_tb: $(VCS_SRCS_DRAM) $(HDRS_DRAM)
	mkdir -p vcs
	python3 check_sus.py
	cd vcs && vcs $(VCS_SRCS_DRAM) $(VCS_FLAGS_DRAM) -l compile.log -top dram_tb -o dram_tb
	bash check_compile_error.sh

.PHONY: run_vcs_dram_tb
run_vcs_dram_tb: vcs/dram_tb $(MEM)
	rm -f vcs/dump.fsdb
	python3 $(PWD)/../bin/get_options.py clock
	python3 $(PWD)/../bin/get_options.py bmem_x
	cd vcs && ./dram_tb -l simulation.log -exitstatus -suppress=ASLR_DETECTED_INFO \
		+TIMEOUT_=$(TIMEOUT) \
		+CLOCK_PERIOD_PS_=$(shell python3 $(PWD)/../bin/get_options.py clock) \
		+BRAM_0_ON_X_ECE411=$(shell python3 $(PWD)/../bin/get_options.py bmem_x) \
		+MEMLST_ECE411="$(shell readlink -f $(MEM))"


#FSM CACHE
VCS_FLAGS_CACHE    = $(COMMON_FLAGS) +incdir+$(PWD)/../hvl/vcs -licqueue -full64 -lca -sverilog -timescale=1ps/1ps -debug_acc+all -kdb -suppress=LCA_FEATURES_ENABLED -msg_config=../vcs_warn.config -xprop=../xprop_cache.config -xprop=flowctrl -assert svaext
VCS_HVL_CACHE := $(COMM_HVL) $(shell find $(PWD)/../hvl/vcs/improved_fsm_cache \
    \( -name '*.sv' -o -name '*.v' -o -name '*.o' -o -name '*.so' \) \
    ! -name 'top_tb.sv' \
	! -name 'dram_tb.sv' \
	! -name 'queue_tb.sv' \
	! -name 'mul_div_tb.sv' \
	! -name 'indexing_queue_tb.sv')
HDRS_CACHE      := $(shell find $(PWD)/../hvl -name '*.svh')
VCS_SRCS_CACHE := $(PKG_SRCS) $(HDL_SRCS) $(VCS_HVL_CACHE) $(SRAM_SRCS) $(DW_IP)

vcs/cache_tb: $(VCS_SRCS_CACHE) $(HDRS_CACHE)
	mkdir -p vcs
	python3 check_sus.py
	cd vcs && vcs $(VCS_SRCS_CACHE) $(VCS_FLAGS_CACHE) -l compile.log -top fsm_cache_tb -o fsm_cache_tb
	bash check_compile_error.sh

.PHONY: run_vcs_cache_tb
run_vcs_cache_tb: vcs/cache_tb $(MEM)
	rm -f vcs/dump.fsdb
	python3 $(PWD)/../bin/get_options.py clock
	python3 $(PWD)/../bin/get_options.py bmem_x
	cd vcs && ./fsm_cache_tb -l simulation.log -exitstatus -suppress=ASLR_DETECTED_INFO \
		+TIMEOUT_=$(TIMEOUT) \
		+CLOCK_PERIOD_PS_=$(shell python3 $(PWD)/../bin/get_options.py clock) \
		+BRAM_0_ON_X_ECE411=$(shell python3 $(PWD)/../bin/get_options.py bmem_x) \
		+MEMLST_ECE411="$(shell readlink -f $(MEM))"


#PARAM QUEUE
VCS_FLAGS_QUEUE    = $(COMMON_FLAGS) +incdir+$(PWD)/../hvl/vcs -licqueue -full64 -lca -sverilog -timescale=1ps/1ps -debug_acc+all -kdb -suppress=LCA_FEATURES_ENABLED -msg_config=../vcs_warn.config -xprop=../xprop_queue.config -xprop=flowctrl -assert svaext
VCS_HVL_QUEUE := $(COMM_HVL) $(shell find $(PWD)/../hvl/vcs/queue \
    \( -name '*.sv' -o -name '*.v' -o -name '*.o' -o -name '*.so' \) \
    ! -name 'top_tb.sv' \
	! -name 'dram_tb.sv' \
	! -name 'improved_fsm_cache_tb.sv' \
	! -name 'mul_div_tb.sv' \
	! -name 'indexing_queue_tb.sv')
HDRS_QUEUE      := $(shell find $(PWD)/../hvl -name '*.svh')
VCS_SRCS_QUEUE := $(PKG_SRCS) $(HDL_SRCS) $(VCS_HVL_QUEUE) $(SRAM_SRCS) $(DW_IP)

vcs/queue_tb: $(VCS_SRCS_QUEUE) $(HDRS_QUEUE)
	mkdir -p vcs
	python3 check_sus.py
	cd vcs && vcs $(VCS_SRCS_QUEUE) $(VCS_FLAGS_QUEUE) -l compile.log -top queue_tb -o queue_tb
	bash check_compile_error.sh

.PHONY: run_vcs_queue_tb
run_vcs_queue_tb: vcs/queue_tb $(MEM)
	rm -f vcs/dump.fsdb
	python3 $(PWD)/../bin/get_options.py clock
	python3 $(PWD)/../bin/get_options.py bmem_x
	cd vcs && ./queue_tb -l simulation.log -exitstatus -suppress=ASLR_DETECTED_INFO \
		+TIMEOUT_=$(TIMEOUT) \
		+CLOCK_PERIOD_PS_=$(shell python3 $(PWD)/../bin/get_options.py clock) \
		+BRAM_0_ON_X_ECE411=$(shell python3 $(PWD)/../bin/get_options.py bmem_x) \
		+MEMLST_ECE411="$(shell readlink -f $(MEM))"

#PARAM INDEXING_QUEUE
VCS_FLAGS_INDEXING_QUEUE    = $(COMMON_FLAGS) +incdir+$(PWD)/../hvl/vcs -licqueue -full64 -lca -sverilog -timescale=1ps/1ps -debug_acc+all -kdb -suppress=LCA_FEATURES_ENABLED -msg_config=../vcs_warn.config -xprop=../xprop_indexing_queue.config -xprop=flowctrl -assert svaext
VCS_HVL_INDEXING_QUEUE := $(COMM_HVL) $(shell find $(PWD)/../hvl/vcs/indexing_queue \
    \( -name '*.sv' -o -name '*.v' -o -name '*.o' -o -name '*.so' \) \
    ! -name 'top_tb.sv' \
	! -name 'dram_tb.sv' \
	! -name 'queue_tb.sv' \
	! -name 'mul_div_tb.sv' \
	! -name 'improved_fsm_cache_tb.sv')
HDRS_INDEXING_QUEUE      := $(shell find $(PWD)/../hvl -name '*.svh')
VCS_SRCS_INDEXING_QUEUE := $(PKG_SRCS) $(HDL_SRCS) $(VCS_HVL_INDEXING_QUEUE) $(SRAM_SRCS) $(DW_IP)

vcs/indexing_queue_tb: $(VCS_SRCS_INDEXING_QUEUE) $(HDRS_INDEXING_QUEUE)
	mkdir -p vcs
	python3 check_sus.py
	cd vcs && vcs $(VCS_SRCS_INDEXING_QUEUE) $(VCS_FLAGS_INDEXING_QUEUE) -l compile.log -top indexing_queue_tb -o indexing_queue_tb
	bash check_compile_error.sh

.PHONY: run_vcs_indexing_queue_tb
run_vcs_indexing_queue_tb: vcs/indexing_queue_tb $(MEM)
	rm -f vcs/dump.fsdb
	python3 $(PWD)/../bin/get_options.py clock
	python3 $(PWD)/../bin/get_options.py bmem_x
	cd vcs && ./indexing_queue_tb -l simulation.log -exitstatus -suppress=ASLR_DETECTED_INFO \
		+TIMEOUT_=$(TIMEOUT) \
		+CLOCK_PERIOD_PS_=$(shell python3 $(PWD)/../bin/get_options.py clock) \
		+BRAM_0_ON_X_ECE411=$(shell python3 $(PWD)/../bin/get_options.py bmem_x) \
		+MEMLST_ECE411="$(shell readlink -f $(MEM))"


#MUL/DIV
VCS_FLAGS_MULDIV    = $(COMMON_FLAGS) +incdir+$(PWD)/../hvl/vcs -licqueue -full64 -lca -sverilog -timescale=1ps/1ps -debug_acc+all -kdb -suppress=LCA_FEATURES_ENABLED -msg_config=../vcs_warn.config -xprop=../xprop_muldiv.config -xprop=flowctrl -assert svaext
VCS_HVL_MULDIV := $(COMM_HVL) $(shell find $(PWD)/../hvl/vcs/mul_div \
    \( -name '*.sv' -o -name '*.v' -o -name '*.o' -o -name '*.so' \) \
    ! -name 'top_tb.sv' \
	! -name 'dram_tb.sv' \
	! -name 'queue_tb.sv' \
	! -name 'indexing_queue_tb.sv' \
	! -name 'improved_fsm_cache_tb.sv')
HDRS_MULDIV      := $(shell find $(PWD)/../hvl -name '*.svh')
VCS_SRCS_MULDIV := $(PKG_SRCS) $(HDL_SRCS) $(VCS_HVL_MULDIV) $(SRAM_SRCS) $(DW_IP)

vcs/muldiv_tb: $(VCS_SRCS_MULDIV) $(HDRS_MULDIV)
	mkdir -p vcs
	python3 check_sus.py
	cd vcs && vcs $(VCS_SRCS_MULDIV) $(VCS_FLAGS_MULDIV) -l compile.log -top mul_div_tb -o mul_div_tb
	bash check_compile_error.sh

.PHONY: run_vcs_muldiv_tb
run_vcs_muldiv_tb: vcs/muldiv_tb $(MEM)
	rm -f vcs/dump.fsdb
	python3 $(PWD)/../bin/get_options.py clock
	python3 $(PWD)/../bin/get_options.py bmem_x
	cd vcs && ./mul_div_tb -l simulation.log -exitstatus -suppress=ASLR_DETECTED_INFO \
		+TIMEOUT_=$(TIMEOUT) \
		+CLOCK_PERIOD_PS_=$(shell python3 $(PWD)/../bin/get_options.py clock) \
		+BRAM_0_ON_X_ECE411=$(shell python3 $(PWD)/../bin/get_options.py bmem_x) \
		+MEMLST_ECE411="$(shell readlink -f $(MEM))"
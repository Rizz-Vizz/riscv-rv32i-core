# =============================================================================
# Makefile  —  Root simulation Makefile for rv32i-core
#
# Targets
# -------
#   make sim_alu      # compile and run ALU unit test
#   make sim_regfile  # compile and run register file unit test
#   make sim_core     # compile and run full integration test
#   make sim_all      # run all three in sequence
#   make clean        # remove build artefacts
#
# Requirements
# ------------
#   Icarus Verilog (iverilog / vvp) installed and on PATH.
#   On Ubuntu/Debian:  sudo apt install iverilog
#   On Windows:        Install from http://bleyer.org/icarus/
# =============================================================================

IVERILOG := iverilog
VVP      := vvp

RTL_DIR  := rtl
MEM_DIR  := mem
TB_DIR   := tb

RTL_SRCS := $(RTL_DIR)/alu.v             \
             $(RTL_DIR)/alu_control.v     \
             $(RTL_DIR)/branch_unit.v     \
             $(RTL_DIR)/control_unit.v    \
             $(RTL_DIR)/decode_unit.v     \
             $(RTL_DIR)/fetch_unit.v      \
             $(RTL_DIR)/load_store_unit.v \
             $(RTL_DIR)/register_file.v   \
             $(RTL_DIR)/rv32i_core.v

.PHONY: all sim_all sim_alu sim_regfile sim_core clean

all: sim_all

sim_all: sim_alu sim_regfile sim_core

# --- ALU unit test ---
sim_alu: build/tb_alu.vvp
	@echo "\n--- Running ALU unit test ---"
	$(VVP) $<

build/tb_alu.vvp: $(TB_DIR)/tb_alu.v $(RTL_DIR)/alu.v | build
	$(IVERILOG) -g2001 -I$(RTL_DIR) -o $@ $^

# --- Register file unit test ---
sim_regfile: build/tb_regfile.vvp
	@echo "\n--- Running register file unit test ---"
	$(VVP) $<

build/tb_regfile.vvp: $(TB_DIR)/tb_register_file.v $(RTL_DIR)/register_file.v | build
	$(IVERILOG) -g2001 -I$(RTL_DIR) -o $@ $^

# --- Integration test ---
sim_core: build/tb_core.vvp
	@echo "\n--- Running core integration test ---"
	$(VVP) $<

build/tb_core.vvp: $(TB_DIR)/tb_rv32i_core.v $(RTL_SRCS) | build
	$(IVERILOG) -g2001 -I$(RTL_DIR) -o $@ $^

build:
	mkdir -p build

clean:
	rm -rf build waves.vcd

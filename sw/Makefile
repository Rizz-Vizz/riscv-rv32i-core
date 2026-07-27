# =============================================================================
# Makefile  —  Cross-compile firmware for rv32i-core
#
# Requirements:
#   riscv32-unknown-elf-gcc  (from riscv-gnu-toolchain, built with --with-arch=rv32i)
#   riscv32-unknown-elf-objcopy
#   riscv32-unknown-elf-objdump  (for disassembly listing)
#
# Usage:
#   make all          # build hello.hex and fib.hex
#   make hello.hex    # build just the hello world binary
#   make fib.hex      # build just the Fibonacci binary
#   make clean        # remove build artefacts
# =============================================================================

CROSS   := riscv32-unknown-elf
CC      := $(CROSS)-gcc
OBJCOPY := $(CROSS)-objcopy
OBJDUMP := $(CROSS)-objdump

CFLAGS  := -march=rv32i -mabi=ilp32 -O1 -nostdlib -nostartfiles -Wall -Wextra
LDFLAGS := -T link.ld

SRCS_COMMON := startup.S

.PHONY: all clean

all: hello.hex fib.hex

# --- hello world ---
hello.elf: $(SRCS_COMMON) hello.c uart.h link.ld
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $(SRCS_COMMON) hello.c

hello.hex: hello.elf
	$(OBJCOPY) -O ihex $< $@
	$(OBJDUMP) -d $< > hello.lst
	@echo "Built $@  (disassembly in hello.lst)"

# --- fibonacci ---
fib.elf: $(SRCS_COMMON) fib.c uart.h link.ld
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $(SRCS_COMMON) fib.c

fib.hex: fib.elf
	$(OBJCOPY) -O ihex $< $@
	$(OBJDUMP) -d $< > fib.lst
	@echo "Built $@  (disassembly in fib.lst)"

clean:
	rm -f *.elf *.hex *.lst

# =============================================================================
# File        : startup.S
# Project     : rv32i-core
# Description : Minimal C runtime startup for bare-metal RV32I targets.
#
#   Sets up the stack pointer, zeroes the BSS segment, and calls main().
#   If main() returns (which it normally won't on bare metal), we spin in
#   an infinite loop to prevent execution falling off into garbage.
#
#   Link this file first in the link step (see Makefile / linker script).
# =============================================================================

    .section .text.startup
    .global _start
    .type   _start, @function

_start:
    # -------------------------------------------------------------------------
    # Step 1: Initialize stack pointer.
    # The linker script exports _stack_top which points to the top of RAM.
    # -------------------------------------------------------------------------
    la   sp, _stack_top

    # -------------------------------------------------------------------------
    # Step 2: Zero out the .bss segment.
    # _bss_start and _bss_end are provided by the linker script.
    # -------------------------------------------------------------------------
    la   a0, _bss_start
    la   a1, _bss_end
bss_loop:
    bge  a0, a1, bss_done
    sw   zero, 0(a0)
    addi a0, a0, 4
    j    bss_loop
bss_done:

    # -------------------------------------------------------------------------
    # Step 3: Call main().  main() should never return for bare-metal programs.
    # -------------------------------------------------------------------------
    call main

    # -------------------------------------------------------------------------
    # Step 4: Spin forever if main() returns (safety net).
    # -------------------------------------------------------------------------
_halt:
    j    _halt

    .size _start, . - _start

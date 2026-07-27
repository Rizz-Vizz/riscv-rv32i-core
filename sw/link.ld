/* =============================================================================
   File        : link.ld
   Project     : rv32i-core
   Description : Linker script for bare-metal RV32I programs.

   Memory layout
   -------------
   FLASH (ROM) : 0x0000_0000  16 KB   instruction + .rodata
   RAM         : 0x0001_0000  16 KB   .data, .bss, stack

   MMIO addresses (not in the linker map, accessed directly in C/asm)
   UART TX     : 0x1000_0000
   GPIO OUT    : 0x2000_0000
   ============================================================================= */

MEMORY {
    FLASH (rx)  : ORIGIN = 0x00000000, LENGTH = 16K
    RAM   (rwx) : ORIGIN = 0x00010000, LENGTH = 16K
}

SECTIONS {
    /* --------------------------------------------------------------------- */
    /* .text : code goes to FLASH, starting with startup                     */
    /* --------------------------------------------------------------------- */
    .text : {
        KEEP(*(.text.startup))  /* _start must be at address 0 */
        *(.text)
        *(.text.*)
        . = ALIGN(4);
    } > FLASH

    /* --------------------------------------------------------------------- */
    /* .rodata : read-only data lives in FLASH                               */
    /* --------------------------------------------------------------------- */
    .rodata : {
        *(.rodata)
        *(.rodata.*)
        . = ALIGN(4);
    } > FLASH

    /* --------------------------------------------------------------------- */
    /* .data : initialised data, stored in FLASH, copied to RAM at startup   */
    /* (For simplicity in simulation, we assume data is already in RAM.)     */
    /* --------------------------------------------------------------------- */
    .data : {
        _data_start = .;
        *(.data)
        *(.data.*)
        . = ALIGN(4);
        _data_end = .;
    } > RAM AT > FLASH

    /* --------------------------------------------------------------------- */
    /* .bss : zero-initialised data in RAM                                   */
    /* --------------------------------------------------------------------- */
    .bss : {
        _bss_start = .;
        *(.bss)
        *(.bss.*)
        *(COMMON)
        . = ALIGN(4);
        _bss_end = .;
    } > RAM

    /* --------------------------------------------------------------------- */
    /* Stack: placed at the top of RAM                                        */
    /* --------------------------------------------------------------------- */
    .stack (NOLOAD) : {
        . = ALIGN(16);
        . = . + 0x1000;         /* 4 KB stack */
        _stack_top = .;
    } > RAM

    /* Discard debug info we don't need for simulation */
    /DISCARD/ :
    {
        *(.comment)
        *(.note*)
    }
}

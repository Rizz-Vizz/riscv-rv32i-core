#!/usr/bin/env python3
"""
hex_gen.py  —  ELF-to-simulation-hex converter for rv32i-core.

Converts a RISC-V ELF binary produced by riscv32-unknown-elf-gcc into the
$readmemh-compatible format used by instr_mem.v and data_mem.v.

Usage
-----
    python3 hex_gen.py firmware.elf firmware.hex
    python3 hex_gen.py firmware.elf firmware.hex --words 4096

Output format: one 32-bit word per line, no address prefix (plain hex).
    xxxxxxxx
    xxxxxxxx
    ...

Requirements
------------
    pip install pyelftools    (or: apt install python3-pyelftools)
"""

import sys
import struct
import argparse

def parse_args():
    p = argparse.ArgumentParser(description="ELF to $readmemh hex converter")
    p.add_argument("elf",  help="Input ELF file")
    p.add_argument("hex",  help="Output hex file")
    p.add_argument("--words", type=int, default=4096,
                   help="Number of 32-bit words in output (default: 4096)")
    p.add_argument("--base", type=lambda x: int(x, 0), default=0,
                   help="Base address of instruction memory (default: 0x0)")
    return p.parse_args()

def elf_to_words(elf_path, base_addr, num_words):
    """
    Walk PT_LOAD segments and copy bytes into a flat word array.
    Returns a list of `num_words` integers (32-bit).
    """
    try:
        from elftools.elf.elffile import ELFFile
    except ImportError:
        sys.exit("Error: pyelftools not found.  Run: pip install pyelftools")

    mem = bytearray(num_words * 4)  # zero-filled

    with open(elf_path, "rb") as f:
        elf = ELFFile(f)
        for seg in elf.iter_segments():
            if seg.header.p_type != "PT_LOAD":
                continue
            load_addr = seg.header.p_paddr
            offset    = load_addr - base_addr
            data      = seg.data()
            if offset < 0 or offset + len(data) > len(mem):
                print(f"  Warning: segment at 0x{load_addr:08x} (size {len(data)}) "
                      f"is out of range — skipping")
                continue
            mem[offset : offset + len(data)] = data
            print(f"  Loaded segment: 0x{load_addr:08x} ({len(data)} bytes)")

    words = []
    for i in range(num_words):
        w = struct.unpack_from("<I", mem, i * 4)[0]
        words.append(w)
    return words

def write_hex(words, hex_path):
    with open(hex_path, "w") as f:
        for w in words:
            f.write(f"{w:08x}\n")
    print(f"  Written {len(words)} words to {hex_path}")

def main():
    args = parse_args()
    print(f"Converting {args.elf} → {args.hex}")
    words = elf_to_words(args.elf, args.base, args.words)
    write_hex(words, args.hex)
    print("Done.")

if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Write the bench's input files into <rundir>: rom.hex (BASIC + KERNAL for the c64rom port, reset vector
-> a stub that sets $00/$01 and jumps to the program's SYS address), ram.hex (64 KB, the program at its load address), rtl/roms/chargen.mif
(the character ROM, one hex byte per line, for sim/fuxxor/dprom_sim.vhd).
usage: prep.py <romdir> <program.prg> <rundir>"""
import os
import re
import sys

romdir, prg, run = sys.argv[1:4]


def rom(name):
    for f in os.listdir(romdir):
        if f.startswith(name):
            return open(os.path.join(romdir, f), "rb").read()
    sys.exit(f"no {name}* in {romdir}")


def hexfile(path, data):
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    with open(path, "w") as f:
        f.write("".join(f"{b:02X}\n" for b in data))


basic, kernal, chars = rom("basic"), bytearray(rom("kernal")), rom("characters")
p = open(prg, "rb").read()
load = p[0] | p[1] << 8
m = re.search(rb"\x9e\s*(\d+)", p[2:40])
entry = int(m.group(1)) if m else load
# no KERNAL boot: a stub at $02A7 (unused) sets the CPU port as IOINIT leaves it, then jumps to the program
STUB = 0x02A7
stub = bytes([0xA9, 0x2F, 0x85, 0x00, 0xA9, 0x37, 0x85, 0x01, 0x4C, entry & 0xFF, entry >> 8])
kernal[0x1FFC], kernal[0x1FFD] = STUB & 0xFF, STUB >> 8
ram = bytearray(65536)
ram[STUB:STUB + len(stub)] = stub
ram[load:load + len(p) - 2] = p[2:]
hexfile(os.path.join(run, "rom.hex"), basic + bytes(kernal))
hexfile(os.path.join(run, "ram.hex"), ram)
hexfile(os.path.join(run, "rtl", "roms", "chargen.mif"), chars)
print(f"{os.path.basename(prg)}: load ${load:04X}, entry ${entry:04X}")

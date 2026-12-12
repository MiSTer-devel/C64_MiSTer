#!/usr/bin/env bash
# GHDL bench of fpga64_sid_iec for a VICE testprog: sh sim/fuxxor/run.sh <program.prg> [run_ms]
# GHDL in $GHDL (default ghdl), ROMs in $ROMDIR (basic*, kernal*, characters* as binary files).
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
RTL=${RTL_DIR:-$HERE/../../rtl}
G=${GHDL:-ghdl}
B=${BUILD_DIR:-$HERE/build}
mkdir -p "$B"
O="--std=08 -frelaxed -fsynopsys --workdir=$B"
if [ ! -f "$B/tb" ] || [ -n "$(find "$RTL" "$HERE" -maxdepth 1 \( -name "*.vhd" -o -name run.sh \) -newer "$B/tb")" ]; then
  # Quartus takes "label: work.X" without "entity"; GHDL does not: the bench compiles copies with it added
  mkdir -p "$B/src"
  for f in "$RTL"/t65/*.vhd "$RTL"/*.vhd; do
    # a case over std_logic_vector without "others" (turbo_speed), 'succ past the last sysCycle, and a register
  # without the FPGA's power-up value, which in simulation stays 'U' and never enables a cycle (rfsh_cycle)
    sed -E -e 's/^([[:space:]]*[A-Za-z0-9_]+[[:space:]]*:[[:space:]]*)work\./\1entity work./' \
           -e 's/(when "11" => turbo_m <= "111";)/\1 when others => null;/' \
           -e "s/preCycle <= sysCycleDef'succ\(preCycle\);/if preCycle \/= sysCycleDef'high then preCycle <= sysCycleDef'succ(preCycle); end if;/" \
           -e 's/^(signal rfsh_cycle[[:space:]]*: unsigned\(1 downto 0\));/\1 := "00";/' \
           "$f" > "$B/src/$(basename "$f")"
  done
  RTL=$B/src
  for f in "$RTL"/T65_Pack.vhd "$RTL"/T65_MCode.vhd "$RTL"/T65_ALU.vhd "$RTL"/T65.vhd \
           "$RTL"/cpu_6510.vhd "$RTL"/spram.vhd "$HERE"/dprom_sim.vhd "$RTL"/fpga64_buslogic.vhd \
           "$RTL"/video_vicII_656x.vhd "$RTL"/fpga64_keyboard.vhd \
           "$HERE"/stubs.vhd "$HERE"/cia6526_old.vhd "$HERE"/cia_wrap.vhd "$RTL"/fpga64_sid_iec.vhd "$HERE"/tb.vhd; do
    $G -a $O "$f"
  done
  (cd "$B" && $G -e $O -o tb tb)
fi
R=$B/run_$(basename "$1" .prg)
mkdir -p "$R"
python3 -I "$HERE/prep.py" "${ROMDIR:?set ROMDIR}" "$1" "$R"
cd "$R" && "$B/tb" -gRUN_MS="${2:-300}" ${TB_ARGS:-} --ieee-asserts=disable

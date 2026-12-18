#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p ghdl_work
for f in race_pkg keypad_scan random_lfsr reaction_timer race_history race_game display_text pmod_clp f1_pmod_top; do
  ghdl -a --std=93 --workdir=ghdl_work "rtl/$f.vhd"
done
for f in tb_keypad_scan tb_race_game tb_display_text tb_pmod_clp tb_f1_pmod_top; do
  ghdl -a --std=93 --workdir=ghdl_work "sim/$f.vhd"
  ghdl -e --std=93 --workdir=ghdl_work "$f"
  ghdl -r --std=93 --workdir=ghdl_work "$f" --assert-level=error --stop-time=3ms
done

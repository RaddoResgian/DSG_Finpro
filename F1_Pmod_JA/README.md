# F1 Pmod JA — Zybo Z7-10

A new standalone FPGA implementation for the photographed Digilent Pmod KYPD (4x4 keypad) and Pmod CLP (16x2 character LCD). This is an RTL-only Vivado project, not a Zynq processing-system application. No external buzzer, breadboard, or external LEDs are required. Uses VHDL-93 style, avoiding process(all), std.env.stop, and the earlier STORE_RESULT/store_result naming conflict.

## IMPORTANT: physical connections

Power OFF before plugging or moving modules. Confirm the board is a Zybo Z7-10, and the LCD is a **3.3 V Pmod CLP Rev B** (the older Rev A requires 5 V supply; do not assume it is compatible). The Pmod KYPD is operated at 3.3 V. Never plug a module backwards or inject 5 V into FPGA pins.

Move the keypad to **JA (XADC)**, configured as standard 3.3 V digital GPIO. No XADC analog IP is required. JF is connected to the Zynq processing system (PS), so this JA design eliminates the need for Vitis, C firmware or a PS block design. If space is limited, use a pin-for-pin 12-pin Pmod extension cable. Keep LCD data header J1 at JD, and LCD control header J2 at JE. Read the PCB silk labels rather than guessing from orientation. If the LCD cannot mate physically with both ports in the required rows, use short appropriate cables.

| Peripheral header | Zybo header |
|---|---|
| Pmod KYPD J1, all 12 pins | JA, matching pin numbers |
| Pmod CLP J1, all 12 pins | JD, matching pin numbers |
| Pmod CLP J2, 6 pins | JE pins 1–6, matching pin numbers |

J2 is a single six-pin connector. **Use JE pins 1–6, not 7–12.** A keyed extension or individual wires can enforce this. Verify pin 5 = GND, pin 6 = 3.3 V; align pin 1 at both ends. CLP J2 pin 4 is NC and need not be driven. Both rows of all 12-pin Pmods have ground at 5/11 and 3.3 V at 6/12.

### Pin-by-pin mapping
| Peripheral signal | Pmod contact | FPGA pin |
|---|---|---|
| COL4 | JA1 | N15 |
| COL3 | JA2 | L14 |
| COL2 | JA3 | K16 |
| COL1 | JA4 | K14 |
| ROW4 | JA7 | N16 |
| ROW3 | JA8 | L15 |
| ROW2 | JA9 | J16 |
| ROW1 | JA10 | J14 |
| LCD DB0 | JD1 | T14 |
| LCD DB1 | JD2 | T15 |
| LCD DB2 | JD3 | P14 |
| LCD DB3 | JD4 | R14 |
| LCD DB4 | JD7 | U14 |
| LCD DB5 | JD8 | U15 |
| LCD DB6 | JD9 | V17 |
| LCD DB7 | JD10 | V18 |
| LCD RS | JE1 | V12 |
| LCD R/W (always 0) | JE2 | W16 |
| LCD E | JE3 | J15 |
| Clock | sysclk | K17 |
| Reset | SW3 | T16 |
| Green LEDs | LD0, LD1, LD2, LD3 | M14, M15, G14, D18 |
| RGB LED6 red/green/blue | LD6 | V16, F17, M17 |

## Operation

Keypad as printed:
```
 1  2  3  A
 4  5  6  B
 7  8  9  C
 0  F  E  D
```

| Key | Function |
|---|---|
| A | Practice mode |
| B | Grand Prix mode (five attempts) |
| C | Choice reaction (match 1–4 to lit onboard LED) |
| E | Start or next round |
| 0 | Normal reaction button |
| 1, 2, 3, 4 | Choice mode response, corresponding to LD0, LD1, LD2, LD3 |
| D | Review history (cycles retained entries, then returns to result) |
| F | Clear session and return to mode screen |
| SW3 | Hardware reset, ON then OFF |

Mode keys A/B/C and F are only handled on menu/result screens. Pressing any keypad key after the arming stage and before GO is a false start. E must be released for 10 ms before countdown. During reaction, an unexpected key or a multi-key scan is WRONG KEY. 5 s without response yields TIMEOUT.

1. Select mode, press and release E.
2. After a 500 ms ready stage, green LEDs LD0,1,2,3 light at one-second intervals. One second later RGB LED6 red lights (fifth).
3. All five stay lit for pseudorandom 1.5–4.0 s. They extinguish simultaneously.
4. Practice/GP: immediately press 0. Choice: at GO only one of LD0–LD3 is illuminated as the target; press the corresponding 1–4 key. In choice mode the target is intentionally the visual cue; the LCD message is informational, not the timing reference.
5. LCD shows reaction time in ms and rating. Press E to repeat or D to review history.
6. GP: five attempts, including invalid ones. The best (minimum) and average of valid attempts appear after round 5, plus count of valid attempts out of five. Invalid attempts are stored but excluded from average. E starts a fresh five-round session. Practice and choice use rolling history of five attempts. Changing mode clears history, as does F/reset.

Example screens (illustrative, not measured data):
```
A PRACTICE
A/B/C MODE E:GO

RT: 0243 ms
GOOD

FALSE START
E:NEXT D:HISTORY

BEST 0238 ms
AVG 0249 ms 5/5

HISTORY 4/5
RT: 0238 ms
```

Rating: Excellent below 220 ms, Good 220–280, Average 281–350, Slow above 350. These are configurable game thresholds, not validated driver-performance benchmarks.

## Files
- race_pkg.vhd: common types, keypad map, ASCII conversion and ratings.
- keypad_scan.vhd: drives a single column low, leaves others high impedance to limit shorting during simultaneous key presses, samples synchronized rows, recognizes the matrix pattern and locks command events until stable release. Key detections are based on a complete scan.
- random_lfsr.vhd: a 16-bit free-running deterministic pseudorandom generator; user-dependent starting instant varies sample.
- reaction_timer.vhd: counts 125,000 periods of the 125 MHz board clock per millisecond; disabled outside REACT.
- race_history.vhd: five-entry shift buffer, valid-only min and integer-truncated average.
- race_game.vhd: game finite state machine and control rules.
- display_text.vhd: formats 16 characters per row for each mode and result.
- pmod_clp.vhd: 8-bit LCD writer, 50 ms initial delay, 3 x 0x30 startup, 0x38 function set, clear, entry mode, display control, and two 16-character lines.
- f1_pmod_top.vhd: connects all components; maps countdown onto board LEDs.
- constraints/zybo_z7_10.xdc: complete PL-pin mapping and clock.
- create_project.tcl: builds fresh Vivado project automatically.
- sim/: five self-checking benches.
- diagrams/system.png: architecture and connector overview.

## Vivado setup
1. Extract the entire ZIP to a folder. Open Vivado with Zynq-7000 device support.
2. In Tcl Console run `source {C:/path/F1_Pmod_JA/create_project.tcl}` (change actual path).
3. The script creates `vivado_project/f1_pmod_ja.xpr` and sets the device xc7z010clg400-1, top f1_pmod_top, and simulation top tb_race_game. No board files needed. The design top is f1_pmod_top, not jf_system_wrapper. Do not import any of the earlier JF project files.
4. Run Behavioral Simulation. Set sim top to each test below and run all. Keep source and testbench files in their respective filesets; do not mix with the earlier project files.
5. Run Synthesis, Implementation, and check for DRC/timing failures (8 ns period). Generate Bitstream only after successful checks.
6. Set board to JTAG mode per the Digilent manual; power OFF to connect modules, then power ON and use the PROG port/Hardware Manager to program the resulting bitstream.
7. Toggle SW3 ON then OFF after LCD power is stable. Wait for initialization.
8. If no LCD text, verify J2 is actually on JE pins 1–6, J1 is JD, module revision and power, and reset. If keypad does not respond, verify JA not JF, all 12 pins seated, and check the keypad bench. Do not use the old bare-LCD pin mapping.

Manual import: create RTL project for xc7z010clg400-1; add RTL files as Design Sources, simulation files as Simulation Sources, XDC as Constraints, use standard VHDL file type, set f1_pmod_top as design top.

## Testbench coverage and verification
- tb_keypad_scan: complete 16-key map, key hold, stable release and multi-key detection.
- tb_race_game: five light stages, reaction measurement, false start, GP stats, fresh GP session, choice, timeout, rolling history and clear.
- tb_display_text: menu, result, false start, GP and history LCD lines.
- tb_pmod_clp: checks startup commands and both 16-character lines across two refreshes.
- tb_f1_pmod_top: accelerated keypad/LED/LCD-write-mode integrated smoke test.
- If GHDL is available locally, run `bash run_ghdl.sh`. Tests use scaled timing generics, not the default hardware timings.

Static file and XDC inventory checked; Vivado/GHDL were not installed in the preparation environment, so actual HDL simulation, synthesis, timing closure and board testing are not yet confirmed. No prebuilt bitstream is included.

Timing limitations: the keypad scans four columns at 100 us per column (0.4 ms per frame), plus two synchronizer clocks. A key is interpreted at the complete-frame boundary, so near-GO classification and display rounding have submillisecond uncertainty. Mechanical contact noise can produce false detection because the first scan is accepted, then release is debounced; the keypad is not a laboratory-grade reaction instrument. Multiple presses spanning different scan frames may not be recognized together. LCD refresh lag does not affect the timer. The RGB red is the fifth light; the other four are green, not five red lights. There is no audible start because no buzzer appears in the supplied hardware.

## Sources
- Zybo Z7 reference manual: https://digilent.com/reference/_media/reference/programmable-logic/zybo-z7/zybo-z7_rm.pdf
- Official XDC: https://github.com/Digilent/digilent-xdc/blob/master/Zybo-Z7-Master.xdc
- Pmod KYPD manual: https://digilent.com/reference/_media/pmod:pmod:pmodkypd_rm.pdf
- Pmod CLP manual: https://digilent.com/reference/_media/pmod:pmod:pmodclp_rm.pdf

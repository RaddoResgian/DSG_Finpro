# Zybo Z7-10 F1 reaction timer — JA keypad
This is the standalone Vivado project replacing the previous JF keypad configuration. Keep the previous projects separate.

## 1. Connect the Pmods with power OFF
- Pmod KYPD J1 → JA, all 12 pins, matching pin numbers.
- Pmod CLP J1 → JD, all 12 pins, matching pin numbers.
- Pmod CLP J2 → JE pins 1–6 only, matching pin numbers.
- Confirm pin 1, ground and 3.3 V power on each connection. Use CLP Rev B (3.3 V). Do not connect 5 V to the FPGA.
- JA is the XADC-labelled connector, used here as digital LVCMOS33 GPIO; no analog IP is used.
- No external buzzer, breadboard or buttons are needed.

## 2. Create project
Extract the ZIP. In Vivado, use the Tcl Console:
```tcl
source {C:/FPGA/F1_Pmod_JA/create_project.tcl}
```
Replace the example folder with the real folder. The script imports the nine VHDL modules, five testbenches and complete XDC.
Check part xc7z010clg400-1 and top f1_pmod_top. Clock is 125 MHz (8 ns). You do not need a block design, jf_system_wrapper, PS7, XSA, Vitis, ARM application or the previous JF files.

## 3. Simulate
Go to Flow Navigator → Run Simulation → Run Behavioral Simulation. Use tb_race_game as simulation top (default). Then repeat for tb_keypad_scan, tb_display_text, tb_pmod_clp, and tb_f1_pmod_top.

## 4. Build and program
Run Synthesis → Run Implementation → check DRC and timing → Generate Bitstream. Set the board boot jumper to JTAG, connect PROG/UART USB with the board correctly powered, open Hardware Manager → Open Target → Auto Connect → Program Device.
Use the generated f1_pmod_top.bit. After programming and LCD power is stable, toggle SW3 ON then OFF. No Vitis is needed.

## 5. Play
A selects practice, B Grand Prix (five attempts), C choice. E starts the round; release it. 0 reacts after lights go out (practice/GP); in choice mode use 1–4 to match LD0–LD3. D cycles history. F clears session. SW3 resets. Four green LEDs and the RGB red LED form the five-light starting sequence.

## 6. Troubleshooting
If the LCD works but the keypad does not, check JA (not JF), all 12 pins, connector alignment, and that you programmed the bitstream from this JA project. If the LCD is blank, check JD and the correct JE row, CLP revision, power and reset. Do not mix constraints from other variants.

Read README.md for the detailed pin mapping, file descriptions, architecture, testbench coverage and timing limitations. This is source code; Vivado/GHDL were not installed during preparation, so full synthesis, simulation and actual board operation must be verified locally.

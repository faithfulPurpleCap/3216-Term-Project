# CHIP-8 font support
Data copied from the team's Google Drive font.txt (16 glyphs, 5 bytes each). chip8_font.v contains a synthesizable lookup table identical to chip8_font.hex. The hex file is also suitable as input to a memory initialization tool. No changes to existing graphics files are needed.

## Simulation
From repository root:
```
iverilog -g2012 -s tb_font -o /tmp/font_sim chip8_font.v tb_font.v
vvp /tmp/font_sim
```
Expected: PASS: all 80 font bytes, 16 addresses and boundaries. Not yet executed in the authoring environment.

## Hardware
Add chip8_font.v and font_demo.v to the existing Quartus project, alongside the three graphics modules, existing VGA_Controller.v and PLL QIP. Do not add tb_font.v to synthesis. Set top entity to font_demo (no .v). Keep verified DE10-Lite device and pin assignments. Compile, review warnings/timing, program the new .sof via USB-Blaster, switch monitor to VGA, press/release KEY0. Expected two rows: 01234567 and 89ABCDEF. This is a standalone demonstration, not actual ROM execution. Restore production top entity after testing; do not commit demo-only QSF changes.

## Integration with CPU and SDRAM
Proposed byte addresses 0x050 through 0x09F. FX29 sets I to 0x050 + 5*(VX & 0xF). DXY5 draws the five bytes starting at I using existing row_valid/row_ready. Agree on base with teammates. For the project's writable SDRAM architecture, load the 80 bytes during initialization and wait for successful writes before CPU start. If the 16-bit SDRAM bus uses word addressing, pack pairs of bytes into 40 words starting at word 0x028, with byte lane order matching CPU fetch/read logic. Do not assume that packing convention without agreement. The standalone lookup ROM does not replace writable CHIP-8 memory. Ailiya/Tomi must connect FX29 and memory loading. No integrated test or board verification is claimed.

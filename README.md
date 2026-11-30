# CHIP-8 VGA subsystem (integration draft)

Add chip8_framebuffer.v, chip8_display.v, chip8_graphics.v to Quartus project; do not change the provided VGA_Controller.v. tb_framebuffer.v is simulation only.

ModelSim commands:
```
vlib work
vlog chip8_framebuffer.v chip8_display.v tb_framebuffer.v
vsim -c tb_framebuffer -do "run -all; quit -f"
```
Or Icarus: `iverilog -g2012 -s tb_framebuffer -o sim chip8_framebuffer.v chip8_display.v tb_framebuffer.v && vvp sim`.

Expected output: PASS: all graphics checks. This is an expected result, not a recorded simulation run.

## CPU interface
All signals in chip8_graphics use pixel_clk. Use existing pll (.inclk0(MAX10_CLK1_50), .c0(pixel_clk)). If CPU runs in another clock domain, add a proper handshake/CDC bridge before connecting it; do not directly cross asynchronous buses. Reset is active low. Pulse draw_start for one clock while idle with stable x/y/height. After start, CPU/memory controller supplies exactly height bytes from I through I+height-1, one per row_valid && row_ready clock. MSB is leftmost. Wait for draw_done, then write collision to VF. Do not issue another draw until done. clear_screen is a one-cycle command that cancels an in-progress draw; system FSM should only clear when idle. Height zero is a no-op. Coordinates wrap initially; overflowing edges clip, subject to team agreement. 10x centered scaling. Framebuffer is a packed 2048-bit register vector, not SDRAM. Synthesis resource/timing fit needs checking.

## Board integration
Instantiate chip8_graphics in DE10_LITE_Golden_Top, route RGB outputs to VGA_R/G/B and sync outputs to VGA_HS/VS. Do not tie off inputs in final project: agree CPU/memory interface first. Add the three design files to 3216Project.qsf (VERILOG_FILE). Keep lab timing module and PLL. Reset must respect team FSM's safe reset policy; synchronize reset release as needed. Existing Lab 5 controller uses inclusive sync-end comparisons; verify monitor timing and discuss any correction before altering provided code.

## Remaining verification
Run standalone tests, compile full Quartus project, check timing/resource usage, test actual monitor, integrate ROM fetch and DXYN CPU handshake, verify IBM logo then Pong/controller input. No full ROM or hardware verification claimed.

// Integrate into DE10_LITE_Golden_Top using the existing Lab 5 PLL and VGA timing.
module chip8_graphics (
    input wire cpu_clk, pixel_clk, reset_n,
    input wire clear_screen, draw_start,
    input wire [7:0] draw_x, draw_y,
    input wire [3:0] sprite_height,
    input wire row_valid,
    input wire [7:0] sprite_data,
    output wire row_ready, draw_done, collision,
    output wire h_sync, v_sync,
    output wire [3:0] red, green, blue
);
    wire [2047:0] pixels;
    wire [31:0] column, row;
    wire disp_ena;
    // Framebuffer writes use cpu_clk; VGA timing and scanout use pixel_clk.
    chip8_framebuffer fb (.clk(cpu_clk), .reset_n(reset_n),
        .clear_screen(clear_screen), .draw_start(draw_start),
        .draw_x(draw_x), .draw_y(draw_y), .sprite_height(sprite_height),
        .row_valid(row_valid), .sprite_data(sprite_data), .row_ready(row_ready),
        .draw_done(draw_done), .collision(collision), .pixels(pixels));
    vga_controller timing (.pixel_clk(pixel_clk), .reset_n(reset_n),
        .h_sync(h_sync), .v_sync(v_sync), .disp_ena(disp_ena),
        .column(column), .row(row));
    chip8_display scaler (.pixels(pixels), .column(column), .row(row),
        .disp_ena(disp_ena), .red(red), .green(green), .blue(blue));
endmodule

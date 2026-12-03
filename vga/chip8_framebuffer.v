// One accepted row per cycle. CPU/memory supplies rows in order.
module chip8_framebuffer (
    input wire clk, reset_n, clear_screen,
    input wire draw_start,
    input wire [7:0] draw_x, draw_y,
    input wire [3:0] sprite_height,
    input wire row_valid,
    input wire [7:0] sprite_data,
    output wire row_ready,
    output reg draw_done, collision,
    output reg [2047:0] pixels
);
    reg busy;
    reg [5:0] x0;
    reg [4:0] y0;
    reg [3:0] height, row_index;
    integer i;
    integer px, py, addr;
    reg hit;
    assign row_ready = busy && !clear_screen && reset_n;

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            pixels <= 0; busy <= 0; draw_done <= 0; collision <= 0;
            x0 <= 0; y0 <= 0; height <= 0; row_index <= 0;
        end else begin
            draw_done <= 0;
            if (clear_screen) begin
                pixels <= 0; busy <= 0; collision <= 0;
            end else if (!busy && draw_start) begin
                x0 <= draw_x[5:0]; y0 <= draw_y[4:0];
                height <= sprite_height; row_index <= 0; collision <= 0;
                busy <= (sprite_height != 0);
                if (sprite_height == 0) draw_done <= 1;
            end else if (row_ready && row_valid) begin
                hit = 0;
                py = y0 + row_index;
                for (i = 0; i < 8; i = i + 1) begin
                    px = x0 + i;
                    // Wrap starting coordinates, clip overflowing sprite edges.
                    if (px < 64 && py < 32 && sprite_data[7-i]) begin
                        addr = py * 64 + px;
                        if (pixels[addr]) hit = 1;
                        pixels[addr] <= ~pixels[addr];
                    end
                end
                collision <= collision | hit;
                if (row_index == height - 1'b1) begin
                    busy <= 0; draw_done <= 1;
                end else row_index <= row_index + 1'b1;
            end
        end
    end
endmodule

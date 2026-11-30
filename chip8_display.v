// Combinational scaler: 640x320 game area, 80-pixel top/bottom margins.
module chip8_display (
    input wire [2047:0] pixels,
    input wire [31:0] column, row,
    input wire disp_ena,
    output reg [3:0] red, green, blue
);
    integer x, y, address;
    always @(*) begin
        red = 0; green = 0; blue = 0;
        x = 0; y = 0; address = 0;
        if (disp_ena && column < 640 && row >= 80 && row < 400) begin
            x = column / 10;
            y = (row - 80) / 10;
            address = y * 64 + x;
            if (pixels[address]) begin
                red = 4'hF; green = 4'hF; blue = 4'hF;
            end
        end
    end
endmodule

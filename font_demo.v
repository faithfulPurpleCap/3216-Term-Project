// Standalone hardware test, not the integrated CHIP-8 CPU.
module font_demo (
    input wire MAX10_CLK1_50,
    input wire [1:0] KEY,
    output wire [3:0] VGA_R, VGA_G, VGA_B,
    output wire VGA_HS, VGA_VS
);
    wire pixel_clk;
    pll clock_gen (.inclk0(MAX10_CLK1_50), .c0(pixel_clk));
    // Assert reset asynchronously, release it on pixel clock edges.
    reg [1:0] reset_pipe;
    always @(posedge pixel_clk or negedge KEY[0]) begin
        if (!KEY[0]) reset_pipe <= 2'b00;
        else reset_pipe <= {reset_pipe[0], 1'b1};
    end
    wire reset_n = reset_pipe[1];
    localparam CLEAR=3'd0, START=3'd1, ROWS=3'd2,
               WAIT_DONE=3'd3, FINISHED=3'd4;
    reg [2:0] state;
    reg [3:0] digit;
    reg [2:0] row_index;
    wire [11:0] font_address;
    wire [7:0] font_data;
    wire valid, row_ready, draw_done, collision;
    wire [7:0] draw_x = 8'd5 + ({5'b0,digit[2:0]} * 8'd7);
    wire [7:0] draw_y = digit[3] ? 8'd20 : 8'd7;
    chip8_font fonts (.vx({4'b0,digit}), .address(font_address + {9'b0,row_index}),
        .font_address(font_address), .valid(valid), .data(font_data));
    always @(posedge pixel_clk or negedge reset_n) begin
        if (!reset_n) begin
            state <= CLEAR; digit <= 0; row_index <= 0;
        end else begin
            case (state)
                CLEAR: state <= START;
                START: begin row_index <= 0; state <= ROWS; end
                ROWS: if (row_ready && valid) begin
                    if (row_index == 4) state <= WAIT_DONE;
                    else row_index <= row_index + 1'b1;
                end
                WAIT_DONE: if (draw_done) begin
                    if (digit == 15) state <= FINISHED;
                    else begin digit <= digit + 1'b1; state <= START; end
                end
                FINISHED: state <= FINISHED;
                default: state <= CLEAR;
            endcase
        end
    end
    chip8_graphics graphics (
        .pixel_clk(pixel_clk), .reset_n(reset_n),
        .clear_screen(state == CLEAR), .draw_start(state == START),
        .draw_x(draw_x), .draw_y(draw_y), .sprite_height(4'd5),
        .row_valid(state == ROWS && valid), .sprite_data(font_data),
        .row_ready(row_ready), .draw_done(draw_done), .collision(collision),
        .h_sync(VGA_HS), .v_sync(VGA_VS),
        .red(VGA_R), .green(VGA_G), .blue(VGA_B));
endmodule

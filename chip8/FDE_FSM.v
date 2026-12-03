module FetchDecodeExecute_FSM #(
    parameter integer CLK_HZ = 50000000,
    parameter integer UART_CLKS_PER_BIT = 434
) (
    input wire clk,
    input wire pixel_clk,
    input wire rst_n,
    input wire run,
    input wire rx,
    output wire h_sync,
    output wire v_sync,
    output wire [3:0] red,
    output wire [3:0] green,
    output wire [3:0] blue,
    output wire sound_active
);
    cpu #(
        .CLK_HZ(CLK_HZ),
        .UART_CLKS_PER_BIT(UART_CLKS_PER_BIT)
    ) chip8 (
        .clk(clk),
        .pixel_clk(pixel_clk),
        .rst_n(rst_n),
        .run(run),
        .rx(rx),
        .h_sync(h_sync),
        .v_sync(v_sync),
        .red(red),
        .green(green),
        .blue(blue),
        .sound_active(sound_active)
    );
endmodule

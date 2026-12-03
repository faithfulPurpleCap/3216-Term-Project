`timescale 1ns/1ps

module tb_core;
    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg run = 1'b0;
    reg rx = 1'b1;
    wire h_sync;
    wire v_sync;
    wire [3:0] red;
    wire [3:0] green;
    wire [3:0] blue;
    wire sound_active;
    always #10 clk = ~clk;

    cpu #(
        .CLK_HZ(60),
        .UART_CLKS_PER_BIT(4)
    ) dut (
        .clk(clk),
        .pixel_clk(clk),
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

    initial begin
        repeat (3) @(negedge clk);

        dut.memory[12'h200] = 8'h60;
        dut.memory[12'h201] = 8'h05;
        dut.memory[12'h202] = 8'h61;
        dut.memory[12'h203] = 8'h03;
        dut.memory[12'h204] = 8'h80;
        dut.memory[12'h205] = 8'h14;
        dut.memory[12'h206] = 8'hA3;
        dut.memory[12'h207] = 8'h00;
        dut.memory[12'h208] = 8'hF0;
        dut.memory[12'h209] = 8'h33;
        dut.memory[12'h20A] = 8'hF1;
        dut.memory[12'h20B] = 8'h55;
        dut.memory[12'h20C] = 8'h60;
        dut.memory[12'h20D] = 8'h00;
        dut.memory[12'h20E] = 8'h61;
        dut.memory[12'h20F] = 8'h00;
        dut.memory[12'h210] = 8'hA3;
        dut.memory[12'h211] = 8'h00;
        dut.memory[12'h212] = 8'hF1;
        dut.memory[12'h213] = 8'h65;
        dut.memory[12'h214] = 8'h12;
        dut.memory[12'h215] = 8'h14;

        rst_n = 1'b1;
        run = 1'b1;
        repeat (100) @(negedge clk);

        if (dut.V[0] !== 8'd8 || dut.V[1] !== 8'd3)
            $fatal(1, "register load/store test failed");
        if (dut.memory[12'h300] !== 8'd8 ||
            dut.memory[12'h301] !== 8'd3 ||
            dut.memory[12'h302] !== 8'd8)
            $fatal(1, "BCD/store memory test failed");
        if (dut.I !== 12'h302)
            $fatal(1, "I register update failed");

        run = 1'b0;
        @(negedge clk);
        dut.memory[12'h200] = 8'hA3;
        dut.memory[12'h201] = 8'h00;
        dut.memory[12'h202] = 8'h60;
        dut.memory[12'h203] = 8'h00;
        dut.memory[12'h204] = 8'h61;
        dut.memory[12'h205] = 8'h00;
        dut.memory[12'h206] = 8'hD0;
        dut.memory[12'h207] = 8'h11;
        dut.memory[12'h208] = 8'hD0;
        dut.memory[12'h209] = 8'h11;
        dut.memory[12'h20A] = 8'h12;
        dut.memory[12'h20B] = 8'h0A;
        dut.memory[12'h300] = 8'h80;
        run = 1'b1;
        repeat (100) @(negedge clk);

        if (dut.graphics.fb.pixels[0] !== 1'b0 || dut.V[15] !== 8'd1)
            $fatal(1, "sprite XOR/collision test failed");

        $display("tb_core passed");
        $finish;
    end
endmodule

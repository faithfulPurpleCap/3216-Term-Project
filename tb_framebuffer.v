`timescale 1ns/1ps
module tb_framebuffer;
    reg clk=0, reset_n=1, clear_screen=0, draw_start=0, row_valid=0;
    reg [7:0] draw_x=0, draw_y=0, sprite_data=0;
    reg [3:0] sprite_height=0;
    wire row_ready, draw_done, collision;
    wire [2047:0] pixels;
    reg [31:0] column=0, row=0;
    reg disp_ena=1;
    wire [3:0] red, green, blue;
    integer errors=0;
    always #5 clk=~clk;
    chip8_framebuffer dut (.clk(clk), .reset_n(reset_n), .clear_screen(clear_screen),
        .draw_start(draw_start), .draw_x(draw_x), .draw_y(draw_y),
        .sprite_height(sprite_height), .row_valid(row_valid), .sprite_data(sprite_data),
        .row_ready(row_ready), .draw_done(draw_done), .collision(collision), .pixels(pixels));
    chip8_display scaler (.pixels(pixels), .column(column), .row(row),
        .disp_ena(disp_ena), .red(red), .green(green), .blue(blue));
    task check;
        input condition;
        input [8*80-1:0] message;
        begin if (condition !== 1'b1) begin errors=errors+1; $display("FAIL: %0s",message); end end
    endtask
    task start;
        input [7:0] x,y;
        input [3:0] n;
        begin @(negedge clk); draw_x=x; draw_y=y; sprite_height=n; draw_start=1;
              @(negedge clk); draw_start=0; end
    endtask
    task send_row;
        input [7:0] bits;
        begin wait(row_ready); sprite_data=bits; row_valid=1;
              @(negedge clk); row_valid=0; end
    endtask
    initial begin
        #1 reset_n=0; #12 reset_n=1; #1;
        check(pixels===0,"reset clears display");
        start(2,3,2); send_row(8'h81);
        check(!draw_done,"first row not complete");
        repeat(2) @(negedge clk);
        send_row(8'h40);
        check(draw_done && !collision,"two-row draw completes without collision");
        check(pixels[194] && pixels[201] && pixels[259],"sprite placement and MSB order");
        column=20; row=110; #1; check({red,green,blue}==12'hFFF,"scaled white pixel");
        column=29; row=119; #1; check(red==15,"last pixel in scaled cell");
        column=30; #1; check(red==0,"adjacent black pixel");
        row=79; #1; check(red==0,"top margin");
        row=400; #1; check(red==0,"bottom margin");
        row=110; column=20; disp_ena=0; #1; check(red==0,"blanking"); disp_ena=1;
        start(2,3,2); send_row(8'h81); send_row(8'h40);
        check(draw_done && collision && pixels===0,"redraw XOR erases and sets collision");
        start(63,31,2); send_row(8'hFF); send_row(8'hFF);
        check(pixels== (2048'b1 << 2047),"right and bottom clipping");
        start(64,32,1); send_row(8'h80); check(pixels[0],"starting coordinate wraps");
        @(negedge clk); clear_screen=1; @(negedge clk); clear_screen=0;
        check(pixels===0 && !collision,"clear instruction");
        start(0,0,0); check(draw_done && !row_ready,"zero height no-op");
        if(errors==0) $display("PASS: all graphics checks");
        else $display("FAIL: %0d checks",errors);
        $finish;
    end
    initial begin #10000; $display("FAIL: timeout"); $finish; end
endmodule

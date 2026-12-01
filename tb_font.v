`timescale 1ns/1ps
module tb_font;
    reg [7:0] vx;
    reg [11:0] address;
    wire [11:0] font_address;
    wire valid;
    wire [7:0] data;
    reg [7:0] expected [0:79];
    integer i,j;
    chip8_font dut (.vx(vx), .address(address), .font_address(font_address),
        .valid(valid), .data(data));
    initial begin
        $readmemh("chip8_font.hex", expected);
        for(i=0;i<16;i=i+1) begin
            vx = 8'hA0 | i;
            for(j=0;j<5;j=j+1) begin
                address = 12'h050 + 5*i+j;
                #1;
                if(font_address !== (12'h050+5*i) || valid !== 1'b1 ||
                   data !== expected[5*i+j] || (^expected[5*i+j] === 1'bx))
                    $fatal(1,"Font mismatch digit=%h row=%d",i,j);
            end
        end
        address=12'h04F; #1;
        if(valid !== 1'b0 || data !== 8'h00) $fatal(1,"Lower boundary");
        address=12'h0A0; #1;
        if(valid !== 1'b0 || data !== 8'h00) $fatal(1,"Upper boundary");
        $display("PASS: all 80 font bytes, 16 addresses and boundaries");
        $finish;
    end
endmodule

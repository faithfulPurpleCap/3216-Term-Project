module chip8_decoder(
	input clk,
	input [15:0] opcode,
	input enable,
	output reg [3:0] c,
	output reg [3:0] x,
	output reg [3:0] y,
	output reg [3:0] n,
	output reg [7:0] nn,
	output reg [11:0] nnn
	);
	
	always @(posedge clk) begin
	
		if(enable) begin
		
			c <= opcode[15:12];
			x <= opcode[11:8];
			y <= opcode[7:4];
			n <= opcode[3:0];
			nn <= opcode[7:0];
			nnn <= opcode[11:0];
		
		end
		
	
	end
	
endmodule

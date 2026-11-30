module delay_timer(
	input clk,
	input rst_n,
	input enable,
	input [7:0] set,
	output reg [7:0] out
	);
	
	reg [7:0] delay;
	reg clk_div;
	
	timer_clk_div div(clk, rst_n, clk_div);
	
	always @(posedge clk or negedge rst_n or posedge clk_div) begin
	
		if(!rst_n) begin
			
			delay <= 8'd0;
		
		end else begin
			
			if(enable == 1'b1) begin
			
				delay <= set;
				
			end else begin
			
				if(delay > 8'd0 && clk_div == 1'b1) begin
					delay <= delay - 8'd1;
				end else begin
					delay <= delay;
				end
				
			end
		
		end
		
	
	end
	
	always @(*) begin
	
		out <= delay;
	
	end
	
endmodule

module sound_timer(
	input clk,
	input rst_n,
	input enable,
	input [7:0] set,
	output reg [7:0] out
	);
	
	reg [7:0] sound;
	reg clk_div;
	
	timer_clk_div div(clk, rst_n, clk_div);
	
	always @(posedge clk or negedge rst_n or posedge clk_div) begin
	
		if(!rst_n) begin
			
			sound <= 8'd0;
		
		end else begin
			
			if(enable == 1'b1) begin
			
				sound <= set;
				
			end else begin
			
				if(sound > 8'd0 && clk_div == 1'b1) begin
					sound <= sound - 8'd1;
				end else begin
					sound <= sound;
				end
				
			end
		
		end
		
	
	end
	
	always @(*) begin
	
		out <= sound;
	
	end
	
endmodule

module timer_clk_div(
	input clk,
	input rst_n,
	output reg out
	);
	
	wire [27:0] div = 28'd50000000 / 60;
	reg [27:0] count;
	
	always @(posedge clk or negedge rst_n) begin
		
		if(!rst_n) begin

			out <= 1'b0;
			count <= div;
			
		end else begin
		
			if(count <= 28'd0) begin
			
				out <= ~out;
				count <= div;
			
			end else begin
			
				count <= count - 28'd1;
			
			end
		
		end
	
	end
	
	
endmodule

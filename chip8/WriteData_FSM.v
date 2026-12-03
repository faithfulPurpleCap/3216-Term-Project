module WriteData_FSM( //Based on Gemini-written code
	input sys_clk,
	input clk,
	input enable,
	input rst_n,
	input [15:0] data,
	input [24:0] target_addr,
	output reg success,
	output reg busy
	);

	
	reg [2:0] state;
//	reg w_ld;
//	wire wr_full;
//	reg wr_en;
//	reg flag;
	
	localparam
		IDLE = 3'd0,
		LOAD_ADDRESS = 3'd1,
		WRITE_DATA = 3'd2,
		CLOSE = 3'd3;
	
//	Sdram_Control mem(
//		.RESET_N(rst_n),
//		.CLK(sys_clk),
//		.WR_DATA(data),
//		.WR(wr_en),
//		.WR_ADDR(target_addr),
//		.WR_MAX_ADDR(25'd33554432),
//		.WR_LENGTH(8'd8),
//		.WR_LOAD(wr_ld),
//		.WR_CLK(clk),
//		.WR_FULL(wr_full),	
//	);
	
	always @(posedge clk or negedge rst_n) begin
	
		if(!rst_n) begin
		
			state <= IDLE;
			w_ld <= 1'b1;
			wr_en <= 1'b0;
			flag <= 1'b0;
		end else begin
		
			case (state)
			
				IDLE: begin
				
					if(enable) begin
						state <= LOAD_ADDRESS;
						wr_en <= 1'b0;
					end
				
				end
				
				LOAD_ADDRESS: begin
				
					w_ld <= 1'b1;
					state <= WRITE_DATA;
				
				end
				
				WRITE_DATA: begin
					
					if (!wr_full) begin
						
						wr_en <= 1'b1;
						flag <= 1'b1;
						state <= CLOSE;
						
					end
				
				end
				
				CLOSE: begin
				
					wr_en <= 1'b0;
					flag <= 1'b0;
					state <= IDLE;
				
				end
		
			endcase
	
		end
		
	end
	
	always @(*) begin
	
		success <= flag;
		
	end
		
	
	always @(*) begin
	
		if(state != IDLE) begin
			busy <= 1'b1;
		end else begin
			busy <= 1'b0;
		end
	
	end
	
endmodule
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
	reg wr_ld;
	wire wr_full;
	wire [15:0] wr_use;
	reg wr_en;
	reg wr_seen_data;
	
	localparam
		IDLE = 3'd0,
		LOAD_ADDRESS = 3'd1,
		WRITE_DATA = 3'd2,
		CLOSE = 3'd3,
		WAIT_WRITE = 3'd4;
	
	Sdram_Control mem(
		.RESET_N(rst_n),
		.CLK(sys_clk),
		.WR_DATA(data),
		.WR(wr_en),
		.WR_ADDR(target_addr),
		.WR_MAX_ADDR(25'h1ffffff),
		.WR_LENGTH(9'd1),
		.WR_LOAD(wr_ld),
		.WR_CLK(clk),
		.WR_FULL(wr_full),
		.WR_USE(wr_use)
	);
	
	always @(posedge clk or negedge rst_n) begin
	
		if(!rst_n) begin
		
			state <= IDLE;
			wr_ld <= 1'b0;
			wr_en <= 1'b0;
			wr_seen_data <= 1'b0;
			success <= 1'b0;
		end else begin
			success <= 1'b0;
		
			case (state)
			
				IDLE: begin
				
					if(enable) begin
						state <= LOAD_ADDRESS;
						wr_ld <= 1'b1;
						wr_en <= 1'b0;
						wr_seen_data <= 1'b0;
					end
				
				end
				
				LOAD_ADDRESS: begin
				
					wr_ld <= 1'b0;
					state <= WRITE_DATA;
				
				end
				
				WRITE_DATA: begin
					
					if (!wr_full) begin
						
						wr_en <= 1'b1;
						state <= CLOSE;
						
					end
				
				end
				
				CLOSE: begin
				
					wr_en <= 1'b0;
					state <= WAIT_WRITE;
				end

				WAIT_WRITE: begin
					if (wr_use != 16'd0)
						wr_seen_data <= 1'b1;
					else if (wr_seen_data) begin
						success <= 1'b1;
						state <= IDLE;
					end
				end
		
			endcase
	
		end
		
	end
	
	always @(*) begin
	
		if(state != IDLE) begin
			busy <= 1'b1;
		end else begin
			busy <= 1'b0;
		end
	
	end
	
endmodule
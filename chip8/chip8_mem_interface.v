module chip8_mem_interface(
	input sys_clk, //mpll.clk0
	input clk, //DE-10 clk
	input rst_n,
	input enable,
	input cmd, //0 for read, 1 for write
	input [24:0] addr,
	inout [15:0] data,
	output reg valid, //SDRAM read success flag
	output reg success,	//SDRAM write success flag
	output reg busy
	);
	
//	reg read_en, write_en;
	reg r_busy, w_busy;
	reg [2:0] state;
	reg [15:0] data_inout;
	
	//Read FSM I/O signals
	reg rd_ld_reg;
	reg rd_reg;
	reg [15:0] out;
	wire rd_use;
	//reg [24:0] addr;
	wire [15:0] word;
	
	//Write FSM I/O signals
	reg w_ld;
	wire wr_full;
	reg wr_en;
	reg flag;
	
	//states
	localparam 
		IDLE = 3'd0,
		R_LOAD_ADDRESS = 3'd1,
		R_WAIT_FIFO = 3'd2,
		R_POP_DATA = 3'd3,
		R_GET_DATA = 3'd4,
		W_LOAD_ADDRESS = 3'd5,
		W_WRITE_DATA = 3'd6,
		W_CLOSE = 3'd7;
	
//	ReadData_FSM rd(.sys_clk(sys_clk), 
//						.clk(clk), 
//						.rst_n(rst_n), 
//						.enable(read_en), 
//						.target_addr(addr), 
//						.data(data), 
//						.valid(valid),
//						.busy(r_busy)
//						);
//	
//	WriteData_FSM wr(
//						.sys_clk(sys_clk),
//						.clk(clk),
//						.enable(write_en),
//						.rst_n(rst_n),
//						.data(data),
//						.target_addr(addr),
//						.success(success),
//						.busy(w_busy)
//						);
						
	Sdram_Control mem(
						.CLK(sys_clk),
						.RD_ADDR(addr),
						.RD_MAX_ADDR(addr + 25'd4),
						.RD_LENGTH(9'd2),
						.RD_LOAD(rd_ld_reg),
						.RD(rd_reg),
						.RD_DATA(word),
						.RD_USE(rd_use),
						.RD_CLK(clk),
						.RESET_N(rst_n),
						.WR(wr_en),
						.WR_ADDR(target_addr),
						.WR_MAX_ADDR(25'd33554432),
						.WR_LENGTH(8'd8),
						.WR_LOAD(wr_ld),
						.WR_CLK(clk),
						.WR_FULL(wr_full)
						);
	
	
	always @(posedge clk or negedge rst_n) begin
	
		if(!rst_n) begin
		
			rd_reg <= 1'b0;
			wr_en <= 1'b0;
			state <= IDLE;
			
		
		end else begin
		
			if(enable) begin
			
				rd_ld_reg <= 1'b0;
				rd_reg   <= 1'b0;
				valid   <= 1'b0;
				success <= 1'b0;
				
				case (state)
				
				IDLE: begin
				
					if(rd_reg && !busy) begin
						rd_ld_reg <= 1'b1;
						state <= R_LOAD_ADDRESS;
					end
					
					if(wr_en && !busy)begin
						state <= W_LOAD_ADDRESS;
						wr_en <= 1'b0;
					end
				
				end
				
				R_LOAD_ADDRESS: begin
					
					if(rd_use == 0) begin
						state <= R_WAIT_FIFO;
					end
				
				end
				
				R_WAIT_FIFO: begin
				
					if(rd_use > 0) begin
						rd_reg <= 1'b1;
						state <= R_POP_DATA;
					end
				
				end
				
				R_POP_DATA: begin
				
					state <= R_GET_DATA;
				
				end
				
				R_GET_DATA: begin
				
					data_inout <= word;
					valid <= 1'b1;
					state <= IDLE;
					rd_reg <= 1'b0;					
				
				end
				
				W_LOAD_ADDRESS: begin
				
					w_ld <= 1'b1;
					state <= W_WRITE_DATA;				
				
				end
				
				W_WRITE_DATA: begin
				
					if (!wr_full) begin
						
						wr_en <= 1'b1;
						success <= 1'b1;
						state <= W_CLOSE;
						
					end
				
				end
				
				W_CLOSE: begin
				
					wr_en <= 1'b0;
					success <= 1'b0;
					state <= IDLE;
				
				end
				
				endcase
			
				
			
			end
			
		end
	
	end
	
	always @(*) begin
	
		if(r_busy || w_busy) begin
			busy <= 1'b1;
		end else begin
			busy <= 1'b0;
		end
	
	end
	
	always @(*) begin
	
		data_inout <= data;
	
	end
	
endmodule
	
	
	
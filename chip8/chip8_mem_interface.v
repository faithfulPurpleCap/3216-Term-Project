module chip8_mem_interface(
	input sys_clk, //mpll.clk0
	input clk, //DE-10 clk
	input rst_n,
	input enable,
	input cmd, //0 for read, 1 for write
	input [24:0] addr,
	input [15:0] write_data,
	output [15:0] read_data,
	output valid, //SDRAM read success flag
	output success,	//SDRAM write success flag
	output reg busy
	);
	
	reg read_en, write_en;
	wire r_busy, w_busy;
	
	ReadData_FSM rd(.sys_clk(sys_clk), 
						.clk(clk), 
						.rst_n(rst_n), 
						.enable(read_en), 
						.target_addr(addr), 
						.data(read_data),
						.valid(valid),
						.busy(r_busy)
						);
	
	WriteData_FSM wr(
						.sys_clk(sys_clk),
						.clk(clk),
						.enable(write_en),
						.rst_n(rst_n),
						.data(write_data),
						.target_addr(addr),
						.success(success),
						.busy(w_busy)
						);
						
	always @(posedge clk or negedge rst_n) begin
	
		if(!rst_n) begin
		
			read_en <= 1'b0;
			write_en <= 1'b0;
			//busy <= 1'b0;
		
		end else begin
		
			if(enable) begin
			
				if(cmd == 1'b0 && !busy) begin
					read_en <= 1'b1;
					write_en <= 1'b0;
				end else if (cmd == 1'b1 && !busy) begin
					write_en <= 1'b1;
					read_en <= 1'b0;
				end	
			
			end else begin
			
				write_en <= 1'b0;
				read_en <= 1'b0;
			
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
	
endmodule
	
	
	
module FetchDecodeExecute_FSM(
	input sys_clk,
	input clk,
	input rst_n,
	input [11:0] pc,
	output control
	);

	
	localparam //FDE FSM states
		INIT = 3'd0, //initialize system
		FETCH = 3'd1, //fetch instruction
		DECODE = 3'd2, //eable decoder
		EXECUTE = 3'd3, //execite instruction
		WAIT = 3'd4; //wait for system processes
	
	localparam //Execution states
		READY = 3'd0, //system is ready for new control signals
		RUNNING = 3'd1; //system us processing data can cannot be interrupted
		
		
	//FSM resgisters
	reg [2:0] state;
	reg fetch_enable;
	wire fetch_busy, valid;
	reg decode_enable;
	reg execution_flag;
	reg exe_enable;
	reg [24:0] addr;
	wire [15:0] opcode;
	
	
	//execution words
	reg c, x, y, n, nn, nnn;
	
	chip8_mem_interface fetcher(.sys_clk(sys_clk),
										.clk(clk),
										.rst_n(rst_n),
										.enable(fetch_enable),
										.cmd(1'b0),
										.addr(addr),
										.data(opcode),
										.valid(valid),
										.busy(fetch_busy)
										);
	decoder d(.clk(clk),
				.opcode(opcode),
				.enable(decode_enable),
				.c(c),
				.x(x),
				.y(y),
				.n(n),
				.nn(nn),
				.nnn(nnn)
				);
				
	cpu chip(.clk(clk),
				.rst(rst_n),
				.start(exe_enable),
				.opcode(opcode)
				);
	
	always @(posedge clk or negedge rst_n) begin
	
		if(!rst_n) begin
			
			//reset system
			if(state != EXECUTE)begin
			
				state <= INIT;
				
			end
		end else begin
			
			case(state)
				
				INIT: begin
				//initialize parameters and wait for everything to boot
					fetch_enable <= 1'b0;
					decode_enable <= 1'b0;
					c <= 1'b0;
					x <= 1'b0;
					y <= 1'b0;
					n <= 1'b0;
					nn <= 1'b0;
					nnn <= 1'b0;
					exe_enable <= 1'b0;
					state <= FETCH;
					execution_flag <= READY;
				end
				
				FETCH: begin
				
					if(!fetch_busy) begin
					fetch_enable <= 1'b1;
					state <= DECODE;
					end
					
				end
				
				DECODE: begin
					if(valid) begin
						fetch_enable <= 1'b0;
						decode_enable <= 1'b1;
						state <= EXECUTE;
					end
				end
				
				
				EXECUTE: begin
					decode_enable <= 1'b0;
					if(execution_flag == READY) begin
						exe_enable <= 1'b1;
						execution_flag <= RUNNING;
					end
					
					if(execution_flag == RUNNING) begin
						state <= WAIT;
					end
				
				end
				
				WAIT: begin
				//Receive completed execution/ signals
					//TODO: implement received completed execution signals, then set
					//execution_flag to READY
					if(execution_flag == READY) begin
						state <= FETCH;
					end
				end
			
			endcase
		
		end
	
	
	
	end
	

	always @(*) begin
	
		addr <= {13'd0, pc};
	
	end

endmodule

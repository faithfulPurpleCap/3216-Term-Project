module FetchDecodeExecute_FSM( //top level file for project

	//FSM signals
	input clk, //De10 clk 50MHz
	input clk100m, //100 MHz pll; remove and turn into register
	input rst_n,
	input [15:0] keys, //potentially turn to reg for UART
	
	//SDRAM signals
	output [12:0] sa,
	output [1:0] ba,
	output [1:0] cs_n,
	output cke,
	output ras_n,
	output cas_n,
	output [1:0] dqm, // == {DRAM_UDQM, DRAM_LDQM}
	inout wire [15:0] data,

	
	
	//VGA signals
	
	
	
	
	//UART signals
	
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
	reg [15:0] opcode;
	reg init_en, init_done;
	
	
	//execution words
	wire [3:0]  c, x, y, n;
	wire [7:0]  nn;
	wire [11:0] nnn;
	wire [11:0] PC;
	wire done;
	
	chip8_mem_interface fetcher(.sys_clk(clk100m),
										.clk(clk),
										.rst_n(rst_n),
										.enable(fetch_enable),
										.cmd(1'b0),
										.addr(addr),
										.read_data(data),
										.write_data(16'd0),
										.valid(valid),
										.busy(fetch_busy)
										);
	chip8_decoder d(.clk(clk),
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
		.keys(keys),
      .c(c), 
		.x(x), 
		.y(y), 
		.n(n), 
		.nn(nn), 
		.nnn(nnn),
      .done(done),
		.PC(PC));
		
	Sdram_Control mem(.SA(sa),
							.BA(ba),
							.CS_N(cs_n),
							.CKE(cke),
							.RAS_N(ras_n),
							.CAS_N(cas_n),
							.DQM(dqm)
							);
	
	bram_to_sdram transfer(.clk(clk),
					.reset_n(rst_n),
					.enable(init_en),
					.clr(),
					.init_done(init_done)
					);
	
	
	always @(posedge clk or negedge rst_n) begin
	
		if(!rst_n) begin
			
			//reset system
				if(execution_flag != RUNNING) begin
					state         <= INIT;
					fetch_enable  <= 1'b0;
					decode_enable <= 1'b0;
					exe_enable    <= 1'b0;
					init_en <= 1'b0;
				end
				
		end else begin
			
			case(state)
				
				INIT: begin
				//initialize parameters and wait for everything to boot
					fetch_enable <= 1'b0;
					decode_enable <= 1'b0;
					exe_enable <= 1'b0;
					init_en <= 1'b0;
					if(init_done) begin
						state <= FETCH;
					end
					execution_flag <= READY;
				end
				
				FETCH: begin
				
					if(!fetch_busy) begin
					fetch_enable <= 1'b1;
					state <= DECODE;
					end
					
				end
				
				DECODE: begin
					fetch_enable <= 1'b0;
					if(valid) begin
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
					exe_enable <= 1'b0;
					if (done) begin
        				execution_flag <= READY;
        				state <= FETCH;
    				end
				end
			
			endcase
		
		end
	
	
	
	end
	

	always @(*) begin
	
		addr <= {13'd0, PC};
		opcode <= data;
	
	end

endmodule

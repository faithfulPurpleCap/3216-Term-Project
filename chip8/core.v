module cpu(
    // inputs
	input	    clk, rst, start,
	//input	    wire [15:0] keys,
    input       [3:0] c, x, y, n,
    input       [7:0] nn,
    input       [11:0] nnn,
	input rx, //UART input
    // outputs
	output      done,
    output      [11:0] PC,
	 
	 //VGA outputs
	 output wire h_sync, v_sync,
    output wire [3:0] red, green, blue
);
// param for FSM for CPU to set control signals, before use in code
localparam IDLE = 2'd0, EXEC = 2'd1, FLAG = 2'd2, DONE = 2'd3, MEM_REQUEST = 3'd4, MEM_WAIT = 3'd5;
reg [1:0] state;


// register file signals
wire [7:0] rs1data, rs2data;
reg [3:0] rs1x;
reg [3:0] rs2y;
reg [3:0] rd;

reg [7:0] data_wb;
reg regwren;

// alu signals
reg [3:0] alu_sel;
wire [7:0] alu_result;
wire alu_flag;

// program counter signals
reg [11:0] pc_next;
reg pc_enable;
reg pc_load;

// stack signals
reg push, pop;
wire [15:0] stack_data_in = {4'd0, PC + 12'd2};
wire [15:0] stack_data_out;
wire [7:0] SP;
wire stack_full, stack_empty;

reg [11:0] I;
reg [3:0] mem_index;

// latched value that writes for operations that need a carry at same time
reg flag_carry;

// timer and key inputs
wire [7:0] delay_val, sound_val;
reg        delay_load, sound_load;

//memory operation signals/inputs
reg mem_enable;
reg mem_cmd;
reg [24:0] addr;
wire [15:0] data;
reg mem_data;
reg mem_busy;
wire busy;
wire valid, success;

//memory clock signals
wire clk100m;


//BCD outputs
reg [7:0] bcd_in;
wire [3:0] bcd_h; //hundreds
wire [3:0] bcd_t; //tens
wire [3:0] bcd_o; //ones


//LFSR outputs
wire [7:0] rand;

//UART wires and signals
wire [7:0] rx_data;
wire rx_valid;
wire [3:0] last_key;
wire key_event;
wire [15:0] keys;

//VGA wires and signals
wire pixel_clk;
reg clear_screen;
reg draw_start;
reg [7:0] draw_x, draw_y;
reg [3:0] sprite_height;
reg [7:0] sprite_data;
wire row_ready, draw_done, collision;
reg row_valid;

reg [3:0] k;
reg [3:0] key_idx;
always @(*) begin
    key_idx = 4'd0;
    for (k = 4'd0; k < 4'd16; k = k + 4'd1) begin
        if (keys[k]) begin
				key_idx = k[3:0];
			end
	end
end



assign done = (state == DONE);

// generates which operations will need the carry flag
wire needs_flag = (c == 4'h8) &&
                  (n == 4'h4 || n == 4'h5 || n == 4'h6 || n == 4'h7 || n == 4'hE);

// map the last digit, n, to opcode and selection of op
always @(*) begin
    case (n)
        4'h4:    alu_sel = 4'h0;  // add
        4'h5:    alu_sel = 4'h1;  // sub
        4'h7:    alu_sel = 4'h2;  // reverse sub
        4'h1:    alu_sel = 4'h3;  // or
        4'h2:    alu_sel = 4'h4;  // and
        4'h3:    alu_sel = 4'h5;  // xor
        4'h6:    alu_sel = 4'h6;  // shr
        4'hE:    alu_sel = 4'h7;  // shl
        default: alu_sel = 4'hF;  // no ALU op
    endcase
end

// combinational control: defaults first, then override per instruction
always @(*) begin
    data_wb   = 8'd0;
    regwren   = 1'b0;
    pc_enable = 1'b0;
    pc_load   = 1'b0;
    pc_next   = nnn;
    push      = 1'b0;
    pop       = 1'b0;
    delay_load = 1'b0;
    sound_load = 1'b0;

    if (state == EXEC) begin
        pc_enable = 1'b1;                       // default: PC <- PC + 2
		  rd = x;
        case (c)
            4'h0: if (nn == 8'hEE) begin
                        pop     = 1'b1;
                        pc_load = 1'b1;
                        pc_next = stack_data_out[11:0];
                  end                           

            4'h1: begin 
                        pc_load = 1'b1;
                        pc_next = nnn;
                  end

            4'h2: begin
                        push    = 1'b1;            // pushes PC+2
                        pc_load = 1'b1;
                        pc_next = nnn;
                  end

            4'h3: if (rs1data == nn) begin       // 3XNN: skip if VX == NN
                        pc_load = 1'b1;
                        pc_next = PC + 12'd4;
                  end

            4'h4: if (rs1data != nn) begin       // 4XNN: skip if VX != NN
                        pc_load = 1'b1;
                        pc_next = PC + 12'd4;
                  end

            4'h5: if (n == 4'h0 && rs1data == rs2data) begin   // 5XY0: skip if VX == VY
                        pc_load = 1'b1;
                        pc_next = PC + 12'd4;
                  end

            4'h6: begin                          // 6XNN: VX = NN
                        regwren = 1'b1;
                        data_wb = nn;
                  end

            4'h7: begin                          // 7XNN: VX += NN (VF untouched)
                        regwren = 1'b1;
                        data_wb = rs1data + nn;
                  end

            4'h8: begin                          // 8XYn
                        regwren = 1'b1;
                        if (n == 4'h0)
                            data_wb = rs2data;      // 8XY0: VX = VY
                        else
                            data_wb = alu_result;
                  end

            4'h9: if (n == 4'h0 && rs1data != rs2data) begin   // 9XY0: skip if VX != VY
                        pc_load = 1'b1;
                        pc_next = PC + 12'd4;
                  end

            4'hB: begin                                         // BNNN: jump to nnn + V0
                    pc_load = 1'b1;
                    pc_next = nnn + {4'd0, rs1data};
                  end

            4'hE: case (nn)
                    8'h9E: if (keys[rs1data[3:0]]) begin      // EX9E: skip if key VX pressed
                        pc_load = 1'b1;
                        pc_next = PC + 12'd4;
                    end
                    8'hA1: if (!keys[rs1data[3:0]]) begin     // EXA1: skip if key VX not pressed
                        pc_load = 1'b1;
                        pc_next = PC + 12'd4;
                    end
                    default: ;
                  endcase

            4'hF: case (nn)
                    8'h07: begin regwren = 1'b1; data_wb = delay_val; end
                    8'h0A: if (!keys) begin
                        regwren = 1'b1;
                        data_wb = {4'd0, key_idx};
                    end else begin
                        pc_enable = 1'b0;
                    end
                    8'h15: delay_load = 1'b1;
                    8'h18: sound_load = 1'b1;
                    8'h1E: ;
						  
						  8'h29: ; //font character instruction
						  
						  8'h33: begin
								//get BCD of VX
								rs1x = x;
								bcd_in = rs1data;	
								
								//write BCD of VX to I, I + 1 and I + 2
								if(!mem_busy) begin
									mem_cmd = 1'b1;
									mem_enable = 1'b1;
									addr = I;
									mem_data = bcd_h;
									
									addr = I + 12'd1;
									mem_data = bcd_t;
									
									addr = I + 12'd2;
									mem_data = bcd_o;
									
									mem_enable = 1'b0;
								end
								
						  end
						  
						  8'h55: ;
						  
						  8'h65: ;
						  
                    default: ;
                  endcase

            4'hA: ; // 

				4'hD:begin
					
					rs1x = x;
					rs2y = y;
					
					draw_x = rs1data & 8'd63;
					draw_y = rs2data & 8'd31;
					
					rd = 4'd15;
					data_wb = 8'd0;
					
					sprite_height = n;
					
					draw_start = 1'b1;
					draw_start = 1'b0;
					
				end //display (VGA output)
				
				4'h0: begin
				
					clear_screen = 1'b1;
					clear_screen = 1'b0;
				end
				 //clear screen
				
				4'hC: begin
					data_wb = nn & rand;
				end
				
				4'hB: begin
				
					rs2y = 4'd0;
					pc_load = 1'b1;
					pc_next = nnn + {4'd0, rs2data};
				
				end
				
            default: ;
        endcase
    
    end else if (state == MEM_REQUEST || state == MEM_WAIT) begin
        rs1x = mem_index;
        rd = mem_index;
        addr = {13'd0, I + {8'd0, mem_index}};
        mem_cmd = (nn == 8'h55);

        if (state == MEM_REQUEST) begin
            mem_enable = 1'b1;
        end else if ((mem_cmd && success) || (!mem_cmd && valid)) begin
            if (!mem_cmd) begin
                regwren = 1'b1;
                data_wb = data[7:0];
            end
        end
					
				
				
//            default: ;
//        endcase
    
    end else if (state == FLAG) begin
        regwren = 1'b1;
        data_wb = {7'd0, flag_carry};
		  rd = 4'hF;
    end

end

// changes btwn states, sets the latch and I
always @(posedge clk or negedge rst) begin
    if (!rst) begin
        state  <= IDLE;
        flag_carry <= 1'b0;
        I      <= 12'd0;
		  mem_index <= 4'd0;
    end else begin
        case (state)
            IDLE: if (start) state <= EXEC;

            EXEC: begin
                flag_carry <= alu_flag;
                if (c == 4'hA) I <= nnn;
                else if (c == 4'hF && nn == 8'h1E) I <= I + rs1data;
					 if (c == 4'hF && (nn == 8'h55 || nn == 8'h65)) begin
                    mem_index <= 4'd0;
                    state <= MEM_REQUEST;
                end else begin
                    state <= needs_flag ? FLAG : DONE;
                end
               
            end

            FLAG: state <= DONE;
				
				MEM_REQUEST: state <= MEM_WAIT;
            MEM_WAIT: begin
                if ((nn == 8'h55 && success) || (nn == 8'h65 && valid)) begin
                    if (mem_index == x)
                        state <= DONE;
                    else begin
                        mem_index <= mem_index + 4'd1;
                        state <= MEM_REQUEST;
                    end
                end
            end
				
            DONE: state <= IDLE;
        endcase
    end
	 
	 
end

	always @(*) begin
	 
		mem_data <= data;
		mem_busy <= busy;
	 end


    register_file rf_chip8 (
        .clk(clk),
        .rst(rst),
        .rs1x(rs1x),
        .rs2y(rs2y),
        .rd(rd),
        .data_wb(data_wb),
        .regwren(regwren),
        .rs1data(rs1data),
        .rs2data(rs2data)
    );

    alu alu_chip8 (
        .rs1x(rs1data),
        .rs2y(rs2data),
        .sel(alu_sel),
        .data_out(alu_result),
        .flag(alu_flag)
    );

    program_counter pc_chip8 (
        .clk(clk),
        .rst(rst),
        .enable(pc_enable),
        .pc_load(pc_load),
        .pc_next(pc_next),
        .PC(PC)
    );

    stack stack_chip8 (
        .clk(clk),
        .rst(rst),
        .push(push),
        .pop(pop),
        .data_i(stack_data_in),
        .data_o(stack_data_out),
        .SP(SP),
        .full(stack_full),
        .empty(stack_empty)
    );

    delay_timer delay_t (
        .clk(clk), 
        .rst_n(rst), 
        .enable(delay_load),
        .set(rs1data),
        .out(delay_val)
        );

    sound_timer sound_t (
        .clk(clk), 
        .rst_n(rst), 
        .enable(sound_load),
        .set(rs1data), 
        .out(sound_val)
        );
		  
	hex_to_bcd(.clk(clk),
				.hex_in(bcd_in),
				.hundreds(bcd_h),
				.tens(bcd_t),
				.ones(bcd_o)
				);
				
	lfsr_8bit lfsr(.clk(clk),
						.rst_n(rst),
						.lfsr(rand)
						);
						
	mpll memclk(.inclk0(clk),
						.c0(clk100m)
						);
	
	chip8_mem_interface mem_interface(.sys_clk(clk100m),
												.clk(clk),
												.rst_n(rst),
												.enable(mem_enable),
												.cmd(mem_cmd),
												.addr(addr),
												.data(data),
												.valid(valid),
												.success(success),
												.busy(busy)
												);
	uart_receiver u_rx(.clk(clk),
							.rst_n(rst),
							.rx(rx),
							.data(rx_data),
							.valid(rx_valid)
							);
							
	key_input(.clk(clk),
				.rst_n(rst),
				.enable(1'b1),
				.rx_data(rx_data),
				.rx_valid(rx_valid),
				.keys(keys),
				.last_key(last_key),
				.key_event(key_event)
				);
	
	pll vgapll(.inclk0(clk),
					.c0(pixel_clk)
					);
					
	chip8_graphics vga(.pixel_clk(pixel_clk),
							.reset_n(rst),
							.clear_screen(clear_screen),
							.draw_start(draw_start),
							.draw_x(draw_x),
							.draw_y(draw_y),
							.sprite_height(sprite_height),
							.row_valid(row_valid),
							.sprite_data(sprite_data),
							.row_ready(row_ready),
							.draw_done(draw_done),
							.collision(collision),
							.h_sync(h_sync),
							.v_sync(v_sync),
							.red(red),
							.green(green),
							.blue(blue)
							);

endmodule


module alu(
    // inputs
    input [7:0] rs1x,
    input [7:0] rs2y,
    input [3:0] sel,

    // outputs
    output reg [7:0] data_out,
    output reg flag
);

    reg [8:0] temp;

    always @(*) begin
        data_out = 8'd0;
        flag = 1'b0;
        temp = 9'd0;

        case (sel)

            // add: rs1x + rs2y (8XY4)
            4'h0: begin
                temp = {1'b0, rs1x} + {1'b0, rs2y};
                data_out = temp[7:0];
                flag = temp[8];
            end

            // sub: rs1x - rs2y (8XY5)
            4'h1: begin
                temp = {1'b0, rs1x} - {1'b0, rs2y};
                data_out = temp[7:0];
                flag = ~temp[8];
            end

            // reverse sub: rs2y - rs1x (8XY7)
            4'h2: begin
                temp = {1'b0, rs2y} - {1'b0, rs1x};
                data_out = temp[7:0];
                flag = ~temp[8];
            end

            // bitwise OR (8XY1)
            4'h3: begin
                data_out = rs1x | rs2y;
            end

            // bitwise AND (8XY2)
            4'h4: begin
                data_out = rs1x & rs2y;
            end

            // bitwise XOR (8XY3)
            4'h5: begin
                data_out = rs1x ^ rs2y;
            end

            // shift right (8XY6)
            4'h6: begin
                data_out = rs1x >> 1;
                flag = rs1x[0];
            end

            // shift left (8XYE)
            4'h7: begin
                data_out = rs1x << 1;
                flag = rs1x[7];
            end

            default: begin
                data_out = 8'd0;
                flag = 1'b0;
            end

        endcase
    end

endmodule

module register_file (
     // inputs
     input      clk,
     input      rst,
     input      [3:0] rs1x,
     input      [3:0] rs2y,
     input      [3:0] rd,
     input      [7:0] data_wb,
     input      regwren,

     // outputs
     output     reg [7:0] rs1data,
     output     reg [7:0] rs2data
 );
    // creating array of 16 8-bit registers
    reg [7:0] V [0:15];
    integer i;

    // block for writing to register file
    always @(posedge clk or negedge rst) begin
        // reset on signal
        if (!rst) begin
            // initialize all register to zero on reset high
            for (i = 0; i < 16; i = i + 1)
                V[i] <= 8'd0;
        end
        // writing back to the register file
        else if (regwren) begin
            V[rd] <= data_wb;
        end
    end

    // block for reading from register file
    always @(*) begin
        rs1data = V[rs1x];
        rs2data = V[rs2y];
    end

endmodule


module program_counter (
    // inputs
    input clk,
    input rst,
    input enable,
    input pc_load,

    // outputs
    input [11:0] pc_next,
    output reg [11:0] PC
);

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            PC <= 12'h200;
        end
        else if (enable) begin
            if (pc_load)
                PC <= pc_next;
            else
                PC <= PC + 12'd2;
        end
    end

endmodule


module stack (
    input clk,
    input rst,

    input push,
    input pop,

    input [15:0] data_i,
    output [15:0] data_o,

    output reg [7:0] SP,
    output full,
    output empty
);

    /* according to space in original interpreters,
   for 16 two-byte entries */
    reg [15:0] stack_space [0:15];

    // flags for minimum and maximum entries
    assign empty = (SP == 0);
    assign full  = (SP == 16);

    // assign top of stack to out
    assign data_o = empty ? 16'd0 : stack_space[SP - 1'b1];

    // push and pop 
    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            SP <= 8'd0;
        end
        else begin
            if (push && !full && !pop) begin
                stack_space[SP] <= data_i;
                SP <= SP + 1'b1;
            end
            else if (pop && !empty && !push) begin
                SP <= SP - 1'b1;
            end
        end
    end

endmodule


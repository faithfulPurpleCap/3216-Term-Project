module cpu #(
    parameter integer CLK_HZ = 50000000,
    parameter integer UART_CLKS_PER_BIT = 434
) (
    input wire clk,
    input wire pixel_clk,
    input wire rst_n,
    input wire run,
    input wire rx,
    output wire h_sync,
    output wire v_sync,
    output wire [3:0] red,
    output wire [3:0] green,
    output wire [3:0] blue,
    output wire sound_active
);
    localparam [4:0] ST_FETCH_HIGH = 5'd0,
                     ST_FETCH_LOW = 5'd1,
                     ST_FETCH_CAPTURE = 5'd2,
                     ST_EXEC = 5'd3,
                     ST_WAIT_KEY = 5'd4,
                     ST_DRAW_READ = 5'd5,
                     ST_DRAW_CAPTURE = 5'd6,
                     ST_DRAW_SEND = 5'd7,
                     ST_DRAW_WAIT = 5'd8,
                     ST_STORE = 5'd9,
                     ST_LOAD_READ = 5'd10,
                     ST_LOAD_CAPTURE = 5'd11,
                     ST_BCD = 5'd12;
    localparam integer TIMER_PERIOD = (CLK_HZ >= 60) ? CLK_HZ / 60 : 1;

    reg [7:0] memory [0:4095];
    reg [7:0] memory_read_data;
    reg [7:0] V [0:15];
    reg [11:0] PC;
    reg [11:0] I;
    reg [11:0] stack [0:15];
    reg [4:0] SP;
    reg [4:0] state;
    reg [15:0] opcode;
    reg [7:0] fetched_high_byte;
    reg [3:0] waiting_register;
    reg [4:0] transfer_index;
    reg [3:0] draw_row;
    reg [7:0] sprite_latch;
    reg [1:0] bcd_index;
    reg [23:0] bcd_latch;
    reg booting;
    reg boot_copy_pending;
    reg [11:0] boot_copy_address;
    reg [11:0] rom_address;
    reg [12:0] loader_address;
    reg run_previous;
    reg [31:0] timer_counter;
    reg [7:0] delay_timer;
    reg [7:0] sound_timer;
    reg clear_screen;
    reg draw_start;
    reg [7:0] draw_x;
    reg [7:0] draw_y;
    reg [3:0] sprite_height;

    reg [11:0] memory_address;
    reg memory_read_enable;
    reg memory_write_enable;
    reg [7:0] memory_write_data;
    wire [31:0] rom_data;

    wire [7:0] rx_data;
    wire rx_valid;
    wire [15:0] keys;
    wire [3:0] last_key;
    wire key_event;
    wire row_ready;
    wire draw_done;
    wire collision;
    wire [7:0] random_value;
    wire [11:0] font_query_address;
    wire [11:0] unused_font_address;
    wire font_valid;
    wire [7:0] font_data;
    wire [7:0] memory_read_byte;
    wire row_valid;
    wire [7:0] vx = V[opcode[11:8]];
    wire [7:0] vy = V[opcode[7:4]];
    integer reset_index;

    initial begin
        booting = 1'b1;
        boot_copy_pending = 1'b0;
        boot_copy_address = 12'd0;
        rom_address = 12'd0;
    end

    assign font_query_address = (state == ST_DRAW_READ ||
                                 state == ST_DRAW_CAPTURE ||
                                 state == ST_DRAW_SEND)
                              ? I + {8'd0, draw_row}
                              : I + {7'd0, transfer_index};
    assign memory_read_byte = font_valid ? font_data : memory_read_data;
    assign row_valid = (state == ST_DRAW_SEND) && row_ready;
    assign sound_active = (sound_timer != 8'd0);

    function [23:0] to_bcd;
        input [7:0] value;
        reg [3:0] hundreds;
        reg [3:0] tens;
        reg [3:0] ones;
        begin
            hundreds = value / 8'd100;
            tens = (value / 8'd10) % 8'd10;
            ones = value % 8'd10;
            to_bcd = {hundreds, tens, ones};
        end
    endfunction

    always @(*) begin
        memory_address = 12'd0;
        memory_read_enable = 1'b0;
        memory_write_enable = 1'b0;
        memory_write_data = 8'd0;

        if (booting) begin
            if (boot_copy_pending) begin
                memory_address = boot_copy_address;
                memory_write_enable = 1'b1;
                memory_write_data = rom_data[7:0];
            end
        end else if (!run) begin
            if (!run_previous && rx_valid && loader_address < 13'h1000) begin
                memory_address = loader_address[11:0];
                memory_write_enable = 1'b1;
                memory_write_data = rx_data;
            end
        end else begin
            case (state)
                ST_FETCH_HIGH: begin
                    memory_address = PC;
                    memory_read_enable = 1'b1;
                end
                ST_FETCH_LOW: begin
                    memory_address = PC + 12'd1;
                    memory_read_enable = 1'b1;
                end
                ST_DRAW_READ: begin
                    memory_address = I + {8'd0, draw_row};
                    memory_read_enable = 1'b1;
                end
                ST_LOAD_READ: begin
                    memory_address = I + {7'd0, transfer_index};
                    memory_read_enable = 1'b1;
                end
                ST_STORE: begin
                    memory_address = I + {7'd0, transfer_index};
                    memory_write_enable = 1'b1;
                    memory_write_data = V[transfer_index[3:0]];
                end
                ST_BCD: begin
                    memory_write_enable = 1'b1;
                    case (bcd_index)
                        2'd0: begin
                            memory_address = I;
                            memory_write_data = {4'd0, bcd_latch[23:20]};
                        end
                        2'd1: begin
                            memory_address = I + 12'd1;
                            memory_write_data = {4'd0, bcd_latch[15:12]};
                        end
                        2'd2: begin
                            memory_address = I + 12'd2;
                            memory_write_data = {4'd0, bcd_latch[7:4]};
                        end
                        default: begin
                            memory_address = I;
                            memory_write_enable = 1'b0;
                        end
                    endcase
                end
                default: ;
            endcase
        end
    end

    always @(posedge clk) begin
        if (memory_write_enable)
            memory[memory_address] <= memory_write_data;
        if (memory_read_enable)
            memory_read_data <= memory[memory_address];
    end

    chip8_rom program_rom (
        .address(rom_address),
        .clock(clk),
        .q(rom_data)
    );

    uart_receiver #(.CLKS_PER_BIT(UART_CLKS_PER_BIT)) uart (
        .clk(clk),
        .rst_n(rst_n),
        .rx(rx),
        .data(rx_data),
        .valid(rx_valid)
    );

    key_input keypad (
        .clk(clk),
        .rst_n(rst_n),
        .enable(run),
        .rx_data(rx_data),
        .rx_valid(rx_valid),
        .keys(keys),
        .last_key(last_key),
        .key_event(key_event)
    );

    lfsr_8bit random_generator (
        .clk(clk),
        .rst_n(rst_n),
        .lfsr(random_value)
    );

    chip8_font font (
        .vx(vx),
        .address(font_query_address),
        .font_address(unused_font_address),
        .valid(font_valid),
        .data(font_data)
    );

    chip8_graphics graphics (
        .cpu_clk(clk),
        .pixel_clk(pixel_clk),
        .reset_n(rst_n),
        .clear_screen(clear_screen),
        .draw_start(draw_start),
        .draw_x(draw_x),
        .draw_y(draw_y),
        .sprite_height(sprite_height),
        .row_valid(row_valid),
        .sprite_data(sprite_latch),
        .row_ready(row_ready),
        .draw_done(draw_done),
        .collision(collision),
        .h_sync(h_sync),
        .v_sync(v_sync),
        .red(red),
        .green(green),
        .blue(blue)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            PC <= 12'h200;
            I <= 12'd0;
            SP <= 5'd0;
            state <= ST_FETCH_HIGH;
            opcode <= 16'd0;
            fetched_high_byte <= 8'd0;
            waiting_register <= 4'd0;
            transfer_index <= 5'd0;
            draw_row <= 4'd0;
            sprite_latch <= 8'd0;
            bcd_index <= 2'd0;
            bcd_latch <= 24'd0;
            booting <= 1'b1;
            boot_copy_pending <= 1'b0;
            boot_copy_address <= 12'd0;
            rom_address <= 12'd0;
            loader_address <= 13'h0200;
            run_previous <= 1'b0;
            timer_counter <= 32'd0;
            delay_timer <= 8'd0;
            sound_timer <= 8'd0;
            clear_screen <= 1'b1;
            draw_start <= 1'b0;
            draw_x <= 8'd0;
            draw_y <= 8'd0;
            sprite_height <= 4'd0;
            for (reset_index = 0; reset_index < 16; reset_index = reset_index + 1)
                V[reset_index] <= 8'd0;
        end else begin
            clear_screen <= 1'b0;
            draw_start <= 1'b0;

            if (booting) begin
                PC <= 12'h200;
                I <= 12'd0;
                SP <= 5'd0;
                state <= ST_FETCH_HIGH;
                timer_counter <= 32'd0;
                delay_timer <= 8'd0;
                sound_timer <= 8'd0;
                loader_address <= 13'h0200;
                run_previous <= 1'b0;
                transfer_index <= 5'd0;
                draw_row <= 4'd0;
                clear_screen <= 1'b1;
                for (reset_index = 0; reset_index < 16; reset_index = reset_index + 1)
                    V[reset_index] <= 8'd0;

                if (!boot_copy_pending) begin
                    boot_copy_pending <= 1'b1;
                    rom_address <= 12'd1;
                end else if (boot_copy_address == 12'hFFF) begin
                    booting <= 1'b0;
                    boot_copy_pending <= 1'b0;
                end else begin
                    boot_copy_address <= boot_copy_address + 12'd1;
                    rom_address <= rom_address + 12'd1;
                end
            end else if (!run) begin
                PC <= 12'h200;
                I <= 12'd0;
                SP <= 5'd0;
                state <= ST_FETCH_HIGH;
                timer_counter <= 32'd0;
                delay_timer <= 8'd0;
                sound_timer <= 8'd0;
                clear_screen <= 1'b1;
                run_previous <= 1'b0;
                transfer_index <= 5'd0;
                for (reset_index = 0; reset_index < 16; reset_index = reset_index + 1)
                    V[reset_index] <= 8'd0;

                if (run_previous)
                    loader_address <= 13'h0200;
                else if (rx_valid && loader_address < 13'h1000)
                    loader_address <= loader_address + 13'd1;
            end else begin
                run_previous <= 1'b1;

                if (timer_counter == TIMER_PERIOD - 1) begin
                    timer_counter <= 32'd0;
                    if (delay_timer != 8'd0)
                        delay_timer <= delay_timer - 8'd1;
                    if (sound_timer != 8'd0)
                        sound_timer <= sound_timer - 8'd1;
                end else begin
                    timer_counter <= timer_counter + 32'd1;
                end

                case (state)
                    ST_FETCH_HIGH: state <= ST_FETCH_LOW;

                    ST_FETCH_LOW: begin
                        fetched_high_byte <= memory_read_data;
                        state <= ST_FETCH_CAPTURE;
                    end

                    ST_FETCH_CAPTURE: begin
                        opcode <= {fetched_high_byte, memory_read_data};
                        PC <= PC + 12'd2;
                        state <= ST_EXEC;
                    end

                    ST_EXEC: begin
                        state <= ST_FETCH_HIGH;
                        case (opcode[15:12])
                            4'h0: begin
                                if (opcode == 16'h00E0) begin
                                    clear_screen <= 1'b1;
                                end else if (opcode == 16'h00EE && SP != 5'd0) begin
                                    SP <= SP - 5'd1;
                                    PC <= stack[SP - 5'd1];
                                end
                            end

                            4'h1: PC <= opcode[11:0];

                            4'h2: begin
                                if (SP < 5'd16) begin
                                    stack[SP] <= PC;
                                    SP <= SP + 5'd1;
                                    PC <= opcode[11:0];
                                end
                            end

                            4'h3: if (vx == opcode[7:0]) PC <= PC + 12'd2;
                            4'h4: if (vx != opcode[7:0]) PC <= PC + 12'd2;
                            4'h5: if (opcode[3:0] == 4'd0 && vx == vy) PC <= PC + 12'd2;

                            4'h6: V[opcode[11:8]] <= opcode[7:0];
                            4'h7: V[opcode[11:8]] <= vx + opcode[7:0];

                            4'h8: begin
                                case (opcode[3:0])
                                    4'h0: V[opcode[11:8]] <= vy;
                                    4'h1: V[opcode[11:8]] <= vx | vy;
                                    4'h2: V[opcode[11:8]] <= vx & vy;
                                    4'h3: V[opcode[11:8]] <= vx ^ vy;
                                    4'h4: begin
                                        V[opcode[11:8]] <= {1'b0, vx} + {1'b0, vy};
                                        V[4'hF] <= ({1'b0, vx} + {1'b0, vy}) >> 8;
                                    end
                                    4'h5: begin
                                        V[opcode[11:8]] <= vx - vy;
                                        V[4'hF] <= (vx >= vy);
                                    end
                                    4'h6: begin
                                        V[opcode[11:8]] <= vx >> 1;
                                        V[4'hF] <= vx[0];
                                    end
                                    4'h7: begin
                                        V[opcode[11:8]] <= vy - vx;
                                        V[4'hF] <= (vy >= vx);
                                    end
                                    4'hE: begin
                                        V[opcode[11:8]] <= vx << 1;
                                        V[4'hF] <= vx[7];
                                    end
                                    default: ;
                                endcase
                            end

                            4'h9: if (opcode[3:0] == 4'd0 && vx != vy) PC <= PC + 12'd2;
                            4'hA: I <= opcode[11:0];
                            4'hB: PC <= opcode[11:0] + {4'd0, V[4'h0]};
                            4'hC: V[opcode[11:8]] <= random_value & opcode[7:0];

                            4'hD: begin
                                V[4'hF] <= 8'd0;
                                if (opcode[3:0] != 4'd0) begin
                                    draw_x <= vx;
                                    draw_y <= vy;
                                    sprite_height <= opcode[3:0];
                                    draw_row <= 4'd0;
                                    draw_start <= 1'b1;
                                    state <= ST_DRAW_READ;
                                end
                            end

                            4'hE: begin
                                case (opcode[7:0])
                                    8'h9E: if (keys[vx[3:0]]) PC <= PC + 12'd2;
                                    8'hA1: if (!keys[vx[3:0]]) PC <= PC + 12'd2;
                                    default: ;
                                endcase
                            end

                            4'hF: begin
                                case (opcode[7:0])
                                    8'h07: V[opcode[11:8]] <= delay_timer;
                                    8'h0A: begin
                                        waiting_register <= opcode[11:8];
                                        state <= ST_WAIT_KEY;
                                    end
                                    8'h15: delay_timer <= vx;
                                    8'h18: sound_timer <= vx;
                                    8'h1E: I <= I + {4'd0, vx};
                                    8'h29: I <= 12'h050 + (vx[3:0] * 12'd5);
                                    8'h33: begin
                                        bcd_latch <= to_bcd(vx);
                                        bcd_index <= 2'd0;
                                        state <= ST_BCD;
                                    end
                                    8'h55, 8'h65: begin
                                        transfer_index <= 5'd0;
                                        state <= (opcode[7:0] == 8'h55)
                                               ? ST_STORE : ST_LOAD_READ;
                                    end
                                    default: ;
                                endcase
                            end

                            default: ;
                        endcase
                    end

                    ST_WAIT_KEY: begin
                        if (key_event) begin
                            V[waiting_register] <= {4'd0, last_key};
                            state <= ST_FETCH_HIGH;
                        end
                    end

                    ST_DRAW_READ: state <= ST_DRAW_CAPTURE;

                    ST_DRAW_CAPTURE: begin
                        sprite_latch <= memory_read_byte;
                        state <= ST_DRAW_SEND;
                    end

                    ST_DRAW_SEND: begin
                        if (row_ready) begin
                            if (draw_row == sprite_height - 1'b1)
                                state <= ST_DRAW_WAIT;
                            else begin
                                draw_row <= draw_row + 4'd1;
                                state <= ST_DRAW_READ;
                            end
                        end
                    end

                    ST_DRAW_WAIT: begin
                        if (draw_done) begin
                            V[4'hF] <= {7'd0, collision};
                            state <= ST_FETCH_HIGH;
                        end
                    end

                    ST_STORE: begin
                        if (transfer_index == {1'b0, opcode[11:8]}) begin
                            I <= I + {8'd0, opcode[11:8]} + 12'd1;
                            state <= ST_FETCH_HIGH;
                        end else begin
                            transfer_index <= transfer_index + 5'd1;
                        end
                    end

                    ST_LOAD_READ: state <= ST_LOAD_CAPTURE;

                    ST_LOAD_CAPTURE: begin
                        V[transfer_index[3:0]] <= memory_read_byte;
                        if (transfer_index == {1'b0, opcode[11:8]}) begin
                            I <= I + {8'd0, opcode[11:8]} + 12'd1;
                            state <= ST_FETCH_HIGH;
                        end else begin
                            transfer_index <= transfer_index + 5'd1;
                            state <= ST_LOAD_READ;
                        end
                    end

                    ST_BCD: begin
                        if (bcd_index == 2'd2)
                            state <= ST_FETCH_HIGH;
                        else
                            bcd_index <= bcd_index + 2'd1;
                    end

                    default: state <= ST_FETCH_HIGH;
                endcase
            end
        end
    end
endmodule

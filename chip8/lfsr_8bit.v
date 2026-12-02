module lfsr_8bit (
    input  wire       clk,
    input  wire       rst_n,    // active-low reset
    output wire       rand_bit, // pseudo-random output bit
    output reg  [7:0] lfsr
);
    // Feedback = XOR of taps 8, 6, 5, 4 (bit indices 7, 5, 4, 3)
    wire feedback = lfsr[7] ^ lfsr[5] ^ lfsr[4] ^ lfsr[3];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            lfsr <= 8'hFF;                 // any NON-ZERO seed
        else
            lfsr <= {lfsr[6:0], feedback}; // shift left, insert feedback
    end

    assign rand_bit = lfsr[7];
endmodule

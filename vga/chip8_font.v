// Font data from the team's font.txt. FONT_BASE is a proposed byte address.
module chip8_font #(parameter [11:0] FONT_BASE = 12'h050)(
    input wire [7:0] vx,
    input wire [11:0] address,
    output wire [11:0] font_address,
    output wire valid,
    output reg [7:0] data
);
    wire [11:0] digit = {8'b0, vx[3:0]};
    wire [11:0] offset = address - FONT_BASE;
    assign font_address = FONT_BASE + (digit << 2) + digit;
    assign valid = (address >= FONT_BASE) && (offset < 12'd80);
    always @(*) begin
        data = 8'h00;
        if (valid) begin
            case (offset)
                12'd0: data = 8'hF0;
                12'd1: data = 8'h90;
                12'd2: data = 8'h90;
                12'd3: data = 8'h90;
                12'd4: data = 8'hF0;
                12'd5: data = 8'h20;
                12'd6: data = 8'h60;
                12'd7: data = 8'h20;
                12'd8: data = 8'h20;
                12'd9: data = 8'h70;
                12'd10: data = 8'hF0;
                12'd11: data = 8'h10;
                12'd12: data = 8'hF0;
                12'd13: data = 8'h80;
                12'd14: data = 8'hF0;
                12'd15: data = 8'hF0;
                12'd16: data = 8'h10;
                12'd17: data = 8'hF0;
                12'd18: data = 8'h10;
                12'd19: data = 8'hF0;
                12'd20: data = 8'h90;
                12'd21: data = 8'h90;
                12'd22: data = 8'hF0;
                12'd23: data = 8'h10;
                12'd24: data = 8'h10;
                12'd25: data = 8'hF0;
                12'd26: data = 8'h80;
                12'd27: data = 8'hF0;
                12'd28: data = 8'h10;
                12'd29: data = 8'hF0;
                12'd30: data = 8'hF0;
                12'd31: data = 8'h80;
                12'd32: data = 8'hF0;
                12'd33: data = 8'h90;
                12'd34: data = 8'hF0;
                12'd35: data = 8'hF0;
                12'd36: data = 8'h10;
                12'd37: data = 8'h20;
                12'd38: data = 8'h40;
                12'd39: data = 8'h40;
                12'd40: data = 8'hF0;
                12'd41: data = 8'h90;
                12'd42: data = 8'hF0;
                12'd43: data = 8'h90;
                12'd44: data = 8'hF0;
                12'd45: data = 8'hF0;
                12'd46: data = 8'h90;
                12'd47: data = 8'hF0;
                12'd48: data = 8'h10;
                12'd49: data = 8'hF0;
                12'd50: data = 8'hF0;
                12'd51: data = 8'h90;
                12'd52: data = 8'hF0;
                12'd53: data = 8'h90;
                12'd54: data = 8'h90;
                12'd55: data = 8'hE0;
                12'd56: data = 8'h90;
                12'd57: data = 8'hE0;
                12'd58: data = 8'h90;
                12'd59: data = 8'hE0;
                12'd60: data = 8'hF0;
                12'd61: data = 8'h80;
                12'd62: data = 8'h80;
                12'd63: data = 8'h80;
                12'd64: data = 8'hF0;
                12'd65: data = 8'hE0;
                12'd66: data = 8'h90;
                12'd67: data = 8'h90;
                12'd68: data = 8'h90;
                12'd69: data = 8'hE0;
                12'd70: data = 8'hF0;
                12'd71: data = 8'h80;
                12'd72: data = 8'hF0;
                12'd73: data = 8'h80;
                12'd74: data = 8'hF0;
                12'd75: data = 8'hF0;
                12'd76: data = 8'h80;
                12'd77: data = 8'hF0;
                12'd78: data = 8'h80;
                12'd79: data = 8'h80;
                default: data = 8'h00;
            endcase
        end
    end
endmodule

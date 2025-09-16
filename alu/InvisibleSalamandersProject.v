module bin16_to_7seg (
    input [15:0] binary,
    output [6:0] HEX0,  // Least significant digit
    output [6:0] HEX1,
    output [6:0] HEX2,
    output [6:0] HEX3  // Most significant digit
);

    wire [3:0] thousands, hundreds, tens, ones;

    // --- Binary to BCD conversion ---
    integer i;
    reg [27:0] shift_reg;  // 16-bit binary + 12 bits for BCD

    always @* begin
        shift_reg = {12'b0, binary};  // Initialize
        for (i = 0; i < 16; i = i + 1) begin
            if (shift_reg[27:24] >= 5) shift_reg[27:24] = shift_reg[27:24] + 3;
            if (shift_reg[23:20] >= 5) shift_reg[23:20] = shift_reg[23:20] + 3;
            if (shift_reg[19:16] >= 5) shift_reg[19:16] = shift_reg[19:16] + 3;
            if (shift_reg[15:12] >= 5) shift_reg[15:12] = shift_reg[15:12] + 3;
            shift_reg = shift_reg << 1;
        end
    end

    assign thousands = shift_reg[27:24];
    assign hundreds  = shift_reg[23:20];
    assign tens      = shift_reg[19:16];
    assign ones      = shift_reg[15:12];

    // --- BCD to 7-segment conversion ---
    function [6:0] bcd_to_7seg;
        input [3:0] bcd;
        begin
            case (bcd)
                4'h0: bcd_to_7seg = ~7'b1111110;
                4'h1: bcd_to_7seg = ~7'b0110000;
                4'h2: bcd_to_7seg = ~7'b1101101;
                4'h3: bcd_to_7seg = ~7'b1111001;
                4'h4: bcd_to_7seg = ~7'b0110011;
                4'h5: bcd_to_7seg = ~7'b1011011;
                4'h6: bcd_to_7seg = ~7'b1011111;
                4'h7: bcd_to_7seg = ~7'b1110000;
                4'h8: bcd_to_7seg = ~7'b1111111;
                4'h9: bcd_to_7seg = ~7'b1110011;
                default: bcd_to_7seg = ~7'b0000000;
            endcase
        end
    endfunction

    assign HEX0 = bcd_to_7seg(ones);
    assign HEX1 = bcd_to_7seg(tens);
    assign HEX2 = bcd_to_7seg(hundreds);
    assign HEX3 = bcd_to_7seg(thousands);

endmodule

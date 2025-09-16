module bin2bcd (
    input [15:0] binary,
    output reg [3:0] thousands,
    output reg [3:0] hundreds,
    output reg [3:0] tens,
    output reg [3:0] ones
);

    integer i;
    reg [27:0] shift_reg;  // 16-bit binary + 12 bits for BCD

    always @* begin
        // Initialize shift register: {12'b0, binary}
        shift_reg = {12'b0, binary};

        // Perform 16 shifts
        for (i = 0; i < 16; i = i + 1) begin
            // Add 3 to any BCD digit >=5 before shifting
            if (shift_reg[27:24] >= 5) shift_reg[27:24] = shift_reg[27:24] + 3;
            if (shift_reg[23:20] >= 5) shift_reg[23:20] = shift_reg[23:20] + 3;
            if (shift_reg[19:16] >= 5) shift_reg[19:16] = shift_reg[19:16] + 3;
            if (shift_reg[15:12] >= 5) shift_reg[15:12] = shift_reg[15:12] + 3;

            // Shift left by 1
            shift_reg = shift_reg << 1;
        end

        // Assign outputs
        thousands = shift_reg[27:24];
        hundreds  = shift_reg[23:20];
        tens      = shift_reg[19:16];
        ones      = shift_reg[15:12];
    end
endmodule

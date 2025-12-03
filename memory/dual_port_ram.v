// Quartus Prime Verilog Template
// True Dual Port RAM with single clock

module dual_port_ram #(
    parameter DATA_WIDTH = 16,
    parameter ADDR_WIDTH = 16
    ) (
    input [(DATA_WIDTH-1):0] data_in_a,
    input [(DATA_WIDTH-1):0] data_in_b,
    input [(ADDR_WIDTH-1):0] addr_a,
    input [(ADDR_WIDTH-1):0] addr_b,
    input we_a,
    input we_b,
    input clk,
    output reg [(DATA_WIDTH-1):0] data_out_a,
    output reg [(DATA_WIDTH-1):0] data_out_b
);

    // Declare the RAM variable
    // RAM body is 128 blocks of 512 16-bit-wide words
    // 65536 total address lines WOW
    reg [DATA_WIDTH-1:0] ram[2**ADDR_WIDTH-1:0];

    initial begin
        // Load program into memory
        // $readmemb("reg_to_reg_asm.bin", ram);
        // $readmemb("./branch_and_jump.bin", ram);
         // $readmemb("./out.bin", ram);
        ram[0] = 16'b0000101010001000;
ram[1] = 16'b0001101000001000;
ram[2] = 16'b1000000010001000;
ram[3] = 16'b0001000000001000;
ram[4] = 16'b0000101010011001;
ram[5] = 16'b0001101000001001;
ram[6] = 16'b1000000010001001;
ram[7] = 16'b0001000000011001;
ram[8] = 16'b0000101010101010;
ram[9] = 16'b0001101000001010;
ram[10] = 16'b1000000010001010;
ram[11] = 16'b0001000000101010;
ram[12] = 16'b0000101000000000;
ram[13] = 16'b0000101000010001;
ram[14] = 16'b0000101000100010;
ram[15] = 16'b0001000100100000;
ram[16] = 16'b0001001101000001;
ram[17] = 16'b0001010101100010;
ram[18] = 16'b0000011110000000;
ram[19] = 16'b0000011110010001;
ram[20] = 16'b0000011110100010;
ram[21] = 16'b0000101010001000;
ram[22] = 16'b0001101000001000;
ram[23] = 16'b1000000010001000;
ram[24] = 16'b0001000000001000;
ram[25] = 16'b0000101010011001;
ram[26] = 16'b0001101000001001;
ram[27] = 16'b1000000010001001;
ram[28] = 16'b0001000000011001;
ram[29] = 16'b0000101010101010;
ram[30] = 16'b0001101000001010;
ram[31] = 16'b1000000010001010;
ram[32] = 16'b0001000000101010;
ram[33] = 16'b0010000000010000;
ram[34] = 16'b0000101011101110;
ram[35] = 16'b0001000000001110;
ram[36] = 16'b1000000010001110;
ram[37] = 16'b0001010001001110;
ram[38] = 16'b0000101011011101;
ram[39] = 16'b0001111010101101;
ram[40] = 16'b1000000010001101;
ram[41] = 16'b0001011000001101;
ram[42] = 16'b0000011011010000;
ram[43] = 16'b1110011100001110;
ram[44] = 16'b0000101000000000;
ram[45] = 16'b0010000000010110;
ram[46] = 16'b0010000000010111;
ram[47] = 16'b0000101011101110;
ram[48] = 16'b0001000000001110;
ram[49] = 16'b1000000010001110;
ram[50] = 16'b0001001110001110;
ram[51] = 16'b0110000000010110;
ram[52] = 16'b1110011100001110;
ram[53] = 16'b0010000000011011;
ram[54] = 16'b0000011110001011;
ram[55] = 16'b0000101001100110;
ram[56] = 16'b0000101011101110;
ram[57] = 16'b0001000000001110;
ram[58] = 16'b1000000010001110;
ram[59] = 16'b0001010000011110;
ram[60] = 16'b0110000010100111;
ram[61] = 16'b1110011100001110;
ram[62] = 16'b0010000000011100;
ram[63] = 16'b0000011110011100;
ram[64] = 16'b0000101001110111;
ram[65] = 16'b0000101001010101;
ram[66] = 16'b0001111111110101;
ram[67] = 16'b0000011110100101;
ram[68] = 16'b0000101011101110;
ram[69] = 16'b0001000000001110;
ram[70] = 16'b1000000010001110;
ram[71] = 16'b0001000101011110;
ram[72] = 16'b1111000000001110;
ram[73] = 16'b0000101000000000;
ram[74] = 16'b0001101010100000;
ram[75] = 16'b0000011110100000;

$readmemb("test_sprite.bin", ram, 16'hA200);




        /*
        // Store initial data into memory
        ram['hC8] = 'h0;
        ram['hC9] = 'h2;
        ram['hCA] = 'h4;
        ram['hCB] = 'hA;*/
    end


    // Port A
    always @(posedge clk) begin
        if (we_a) begin
            ram[addr_a] <= data_in_a;
            data_out_a <= data_in_a;
        end else begin
            data_out_a <= ram[addr_a];
        end
    end

    // Port B
    always @(posedge clk) begin
        if (we_b) begin
            ram[addr_b] <= data_in_b;
            data_out_b <= data_in_b;
        end else begin
            data_out_b <= ram[addr_b];
        end
    end

endmodule

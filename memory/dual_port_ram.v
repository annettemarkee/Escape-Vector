// Quartus Prime Verilog Template
// True Dual Port RAM with single clock

module dual_port_ram #(
    parameter DATA_WIDTH = 16,
    parameter ADDR_WIDTH = 8,
    parameter FAKE_ADDR_WIDTH = 16
    ) (
    input [(DATA_WIDTH-1):0] data_in_a,
    input [(DATA_WIDTH-1):0] data_in_b,
    input [(FAKE_ADDR_WIDTH-1):0] addr_a,
    input [(FAKE_ADDR_WIDTH-1):0] addr_b,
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

    wire [ADDR_WIDTH-1:0] real_addr_a;
    assign real_addr_a = addr_a & 8'hFF;

    wire [ADDR_WIDTH-1:0] real_addr_b;
    assign real_addr_b = addr_b & 8'hFF;

    initial begin
        // Load program into memory
        // $readmemb("reg_to_reg_asm.bin", ram);
        //$readmemb("./load_and_store_asm.bin", ram);
        ram[0] = 16'b0010110010000100;
        ram[1] = 16'b0010110010010101;
        ram[2] = 16'b0010110010100110;
        ram[3] = 16'b0010110010110111;
        ram[4] = 16'b0010000000100001;
        ram[5] = 16'b0001000001000010;
        ram[6] = 16'b0101111101100011;
        ram[7] = 16'b0000000100100001;
        ram[8] = 16'b0000000000010000;
        ram[9] = 16'b0000000000100011;
        ram[10] = 16'b0000000000100010;
        ram[11] = 16'b0000111101000000;
        ram[12] = 16'b0000111101010001;
        ram[13] = 16'b0000111101100010;
        ram[14] = 16'b0000111101110011;
        ram[15] = 16'b0000010100000000;
        ram[16] = 16'b0000010100010001;
        ram[17] = 16'b0000010100100010;
        ram[18] = 16'b0000010100110011;
        ram[19] = 16'b0000011101000000;
        ram[20] = 16'b0000011101010001;
        ram[21] = 16'b0000011101100010;
        ram[22] = 16'b0000011101110011;
        ram[23] = 16'b0000010100000010;
        ram[24] = 16'b0000101000100001;
        ram[25] = 16'b0000101000100011;
        ram[26] = 16'b0000000000010000;
        ram[27] = 16'b0000111101000000;
        ram[28] = 16'b0000111101010001;
        ram[29] = 16'b0000111101100010;
        ram[30] = 16'b0000111101110011;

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
            data_out_a <= ram[real_addr_a];
        end
    end

    // Port B
    always @(posedge clk) begin
        if (we_b) begin
            ram[addr_b] <= data_in_b;
            data_out_b <= data_in_b;
        end else begin
            data_out_b <= ram[real_addr_b];
        end
    end

endmodule

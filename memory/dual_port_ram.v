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
         $readmemb("./out.bin", ram);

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

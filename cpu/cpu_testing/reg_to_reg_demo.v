/*
Run this to demo reg-to-reg instructions for Lab 4.
Instantiates cpu_top with asm->assembler output loaded into memory.
Outputs results to 7seg display.
*/

module reg_to_reg_demo (
    BTN_ADVANCE,
    BTN_RESET,
    HEX0,
    HEX1,
    HEX2,
    HEX3,
    HEX4,
    HEX5,
);

    // Inputs: Advance button, reset button
    input wire BTN_ADVANCE;
    input wire BTN_RESET;

    // Buttons are HIGH and pressed to go LOW, so invert them
    wire advance_inverted;
    wire reset_inverted;
    assign advance_inverted = ~BTN_ADVANCE;
    assign reset_inverted = ~BTN_RESET;

    // Outputs: 7-seg display signals for each digit
    output wire [6:0] HEX0;
    output wire [6:0] HEX1;
    output wire [6:0] HEX2;
    output wire [6:0] HEX3;
    output wire [6:0] HEX4;
    output wire [6:0] HEX5;

    // Locals: CPU and RAM I/O
    // RAM In, CPU Out
    wire [15:0] data_in_a, data_in_b;
    wire [15:0] addr_a, addr_b;
    wire write_enable_a;
    wire write_enable_b;

    // RAM Out, CPU In
    wire [15:0] data_out_a, data_out_b;

    // FSM Out
    wire [15:0] display_a, display_b;

    // Instantiate memory

    dual_port_ram ram_internal (
    .data_in_a(data_in_a),
    .data_in_b(data_in_b),
    .addr_a(addr_a),
    .addr_b(addr_b),
    .we_a(write_enable_a),
    .we_b(write_enable_b),
    .clk(advance_inverted),
    .data_out_a(data_out_a),
    .data_out_b(data_out_b)
);

    // Instantiate CPU

cpu_top cpu_internal (
    .clock(advance_inverted),
    .reset(reset_inverted),
    .memory_port_a_in(data_in_a),
    .memory_port_a_out(data_out_a),
    .memory_port_a_address(addr_a),
    .memory_port_a_enable(write_enable_a),
);

    // TODO: Read file and place in ram
        // reg [7:0] my_memory [0:255];
        // $readmemh("reg_to_reg_asm.bin", my_memory);

    // TODO: Read register values

    // Display register values on 7-seg
    // FPGA Digit Layout:
    // R0   R1      |   R2   R3     |   R4   R5
    // HEX5 HEX4    |   HEX3 HEX2   |   HEX1 HEX0
    bch_to_sev_seg register_0 (
        .bch(display_a[7:4]), // TODO: Change to R0 contents
        .seven_seg(HEX5)
    );
    bch_to_sev_seg register_1 (
        .bch(display_a[3:0]), // TODO: Change to R1 contents
        .seven_seg(HEX4)
    );
    bch_to_sev_seg register_2 (
        .bch(block_index[3:0]), // TODO: Change to R2 contents
        .seven_seg(HEX3)
    );
    bch_to_sev_seg register_3 (
        .bch({1'b0, block_index[6:4]}), // TODO: Change to R3 contents
        .seven_seg(HEX2)
    );
    bch_to_sev_seg register_4 (
        .bch(display_b[7:4]), // TODO: Change to R4 contents
        .seven_seg(HEX1)
    );
    bch_to_sev_seg register_5 (
        .bch(display_b[3:0]), // TODO: Change to R5 contents
        .seven_seg(HEX0)
    );

endmodule

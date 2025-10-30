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
    wire [6:0] SEG_A1;
    wire [6:0] SEG_A0;
    wire [6:0] SEG_B1;
    wire [6:0] SEG_B0;
    wire [6:0] SEG_C1;
    wire [6:0] SEG_C0;

    output wire [6:0] HEX0;
    output wire [6:0] HEX1;
    output wire [6:0] HEX2;
    output wire [6:0] HEX3;
    output wire [6:0] HEX4;
    output wire [6:0] HEX5;

    // Assign 7-seg encoded vals to correct hex (reverse order)
    assign HEX0 = SEG_C1;
    assign HEX1 = SEG_C0;
    assign HEX2 = SEG_B1;
    assign HEX3 = SEG_B0;
    assign HEX4 = SEG_A1;
    assign HEX5 = SEG_A0;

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

    // Instantiate cpu_top

    // Instantiate dual_port_ram

    // Read file
    
    // Place it in ram

    // Read register values

    // Display register values

    // Display Logic: Show displays on 7-seg
        // Display A Value
            bch_to_sev_seg digit_6 (
                .bch(display_a[7:4]),
                .seven_seg(SEG_A1)
            );
            bch_to_sev_seg digit_5 (
                .bch(display_a[3:0]),
                .seven_seg(SEG_A0)
            );
        // Display block index to 7seg
            bch_to_sev_seg digit_4 (
                .bch(block_index[3:0]),
                .seven_seg(SEG_B1)
            );
            bch_to_sev_seg digit_3 (
                .bch({1'b0, block_index[6:4]}), // there is no 8th bit
                .seven_seg(SEG_B0)
            );
        // Display B Value
            bch_to_sev_seg digit_2 (
                .bch(display_b[7:4]),
                .seven_seg(SEG_C1)
            );
            bch_to_sev_seg digit_1 (
                .bch(display_b[3:0]),
                .seven_seg(SEG_C0)
            );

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

    cpu_top cpu_internal (
        .clock(advance_inverted),
        .reset(reset_inverted),
        .memory_port_a_in(data_in_a),
        .memory_port_a_out(data_out_a),
        .memory_port_a_address(addr_a),
        .memory_port_a_enable(write_enable_a),
    );


endmodule

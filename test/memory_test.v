/*
Run this to test memory for Lab 3.
Instantiates dual_port_ram and memory_fsm.
Connects them to perform memory_fsm's tests.
Outputs results to 7seg display.

Please keep my silly indentation it's nice for collapsing things <3
*/

module memory_test (
    BTN_ADVANCE,
    BTN_RESET,
    BTN_INCREMENT_BINDEX,
    HEX0,
    HEX1,
    HEX2,
    HEX3,
    HEX4,
    HEX5,
    LEDS
);

            wire [3:0] state;
            wire [6:0] block_index;

    // Declarations: Inputs, Outputs, Locals
        // Inputs: Clock from board, physical BTN_RESET button
            input wire BTN_ADVANCE;
            input wire BTN_RESET;
            input wire BTN_INCREMENT_BINDEX;
            // Buttons are HIGH and pressed to go LOW, so invert them
            wire advance_inverted;
            wire reset_inverted;
            wire inc_bindex;
				wire inc_bindex_inverted;
            assign advance_inverted = ~BTN_ADVANCE;
            assign reset_inverted = ~BTN_RESET;
            assign inc_bindex_invernted = ~BTN_INCREMENT_BINDEX;

        // Outputs: 7-seg display signals for each digit
            wire [6:0] SEG_A1;
            wire [6:0] SEG_A0;
				wire [6:0] SEG_BINDEX0;
            wire [6:0] SEG_BINDEX1;
            wire [6:0] SEG_B1;
            wire [6:0] SEG_B0;

            output wire [6:0] HEX0;
            output wire [6:0] HEX1;
            output wire [6:0] HEX2;
            output wire [6:0] HEX3;
            output wire [6:0] HEX4;
            output wire [6:0] HEX5;

            output wire [9:0] LEDS;

            // prepend 7 zeros, to the 3 lsb of state
            assign LEDS = {state[2:0], block_index};

            // Assign 7-seg encoded vals to correct hex
            assign HEX0 = SEG_B0;
            assign HEX1 = SEG_B1;
            assign HEX2 = SEG_A0;
            assign HEX3 = SEG_A1;
            assign HEX4 = SEG_BINDEX0;
            assign HEX5 = SEG_BINDEX1;


        // Locals: RAM and FSM Inputs / Outputs
            // RAM In, FSM Out
            wire [15:0] data_in_a, data_in_b;
            wire [15:0] addr_a, addr_b;
            wire write_enable_a;
            wire write_enable_b;
            // RAM Out, FSM In
            wire [15:0] data_out_a, data_out_b;
            // FSM Out
            wire [15:0] display_a, display_b;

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
                .seven_seg(SEG_BINDEX0)
            );
            bch_to_sev_seg digit_3 (
                .bch({1'b0, block_index[6:4]}), // there is no 8th bit
                .seven_seg(SEG_BINDEX1)
            );
        // Display B Value
            bch_to_sev_seg digit_2 (
                .bch(display_b[7:4]),
                .seven_seg(SEG_B1)
            );
            bch_to_sev_seg digit_1 (
                .bch(display_b[3:0]),
                .seven_seg(SEG_B0)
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

    memory_fsm fsm (
        .clock(advance_inverted),
        .reset(reset_inverted),
        .increment_block_index(inc_bindex_invernted),
        .data_out_a(data_out_a),
        .data_out_b(data_out_b),
        .data_in_a(data_in_a),
        .data_in_b(data_in_b),
        .addr_a(addr_a),
        .addr_b(addr_b),
        .write_enable_a(write_enable_a),
        .write_enable_b(write_enable_b),
        .display_a(display_a),
        .display_b(display_b),
        .state(state),
        .block_index(block_index)
    );

endmodule

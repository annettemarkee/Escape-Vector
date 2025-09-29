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
    SEG_A0,
    SEG_A1,
    SEG_ASTATE,
    SEG_BSTATE,
    SEG_B0,
    SEG_B1
);
    // Declarations: Inputs, Outputs, Locals
        // Inputs: Clock from board, physical BTN_RESET button
            input wire BTN_ADVANCE;
            input wire BTN_RESET;
            // Buttons are HIGH and pressed to go LOW, so invert them
            wire advance_inverted;
            wire reset_inverted;
            assign advance_inverted = ~BTN_ADVANCE;
            assign reset_inverted = ~BTN_RESET;

        // Outputs: 7-seg display signals for each digit
            /* 
            Digits on board: 
                65 | 43 | 21
            Intended display:
                SEG_A1 SEG_A0 | SEG_ASTATE SEG_BSTATE | SEG_B1 SEG_B0
            */
            output wire [6:0] SEG_A1;
            output wire [6:0] SEG_A0;
            output wire [6:0] SEG_ASTATE;
            output wire [6:0] SEG_BSTATE;
            output wire [6:0] SEG_B1;
            output wire [6:0] SEG_B0;

        // Locals: RAM and FSM Inputs / Outputs
            // RAM In
            wire [15:0] data_a, data_b;
            wire [15:0] addr_a, addr_b;
            wire write_enable_a;
            wire write_enable_b;
            // RAM Out
            wire [15:0] d_out_a, d_out_b;
            // FSM Out
            wire [15:0] display_a, display_b;
            wire [3:0] state_a, state_b;

    // Display Logic: Show displays on 7-seg
        // Display A Value
            bch_to_sev_seg digit_6 (
                .bch(display_a[7:4]),
                .seven_seg(SEG_A1)
            );
            bch_to_sev_seg digit_5 (
                .bch(display_a[3:0]),
                .seven_seg(SEG_01)
            );
        // Display A / B States
            bch_to_sev_seg digit_4 (
                .bch(state_a),
                .seven_seg(SEG_ASTATE)
            );
            bch_to_sev_seg digit_3 (
                .bch(state_b),
                .seven_seg(SEG_BSTATE)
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
        data_a,
        data_b,
        addr_a,
        addr_b,
        write_enable_a,
        write_enable_b,
        advance_inverted,
        d_out_a,
        d_out_b
    );

    memory_fsm fsm (
        
        /*
        Take in dout
        Play with it
        Send it in through data and addr
        Use BTN_ADVANCE too
        */
    );

/*
    memory_fsm fsm (
        advance_inverted,
        reset_inverted,
        flags_write_enable,
        regEnable,
        opcode,
        muxAsel,
        muxBsel,
        regloadEnable,
        regload,
        readout_reg_selector
    );
*/
endmodule

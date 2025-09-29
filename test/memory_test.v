/*
Run this to test memory for Lab 3.
Instantiates dual_port_ram and memory_fsm.
Connects them to perform memory_fsm's tests.
Outputs results to 7seg display.

Please keep my silly indentation it's nice for collapsing things <3
*/

module memory_test (
    clock,
    reset,
    HEX0,
    HEX1,
    HEX2,
    HEX3
);
    // Declarations: Inputs, Outputs, Locals
        // Inputs: Clock from board, physical reset button
            input wire clock;
            input wire reset;
            // Buttons are HIGH and pressed to go LOW, so invert them
            wire clock_real;
            wire reset_real;
            assign clock_real = ~clock;
            assign reset_real = ~reset;

        // Outputs: Four 7-seg display signals
            output wire [6:0] HEX0;
            output wire [6:0] HEX1;
            output wire [6:0] HEX2;
            output wire [6:0] HEX3;

        // Locals: 
            wire [15:0] ram_out;
            wire [15:0] data_a, data_b;
            wire [15:0] addr_a, addr_b;

    // Display Logic: Convert ram_out to 7-seg displays
        bch_to_sev_seg d0 (
            .bch(ram_out[3:0]),
            .seven_seg(HEX0)
        );  // least significant 
        bch_to_sev_seg d1 (
            .bch(ram_out[7:4]),
            .seven_seg(HEX1)
        );
        bch_to_sev_seg d2 (
            .bch(ram_out[11:8]),
            .seven_seg(HEX2)
        );
        bch_to_sev_seg d3 (
            .bch(ram_out[15:12]),
            .seven_seg(HEX3)
        );  // most significant

/*
    alu_datapath alu_internal (
        clock_real,
        reset_real,  // passed through to stateful components
        flags_write_enable,  // controls if the alu's flags output is written to flags register
        regEnable,  // selector bits for what register(s) to write to
        opcode,  // 12b opcode
        muxAsel,
        muxBsel,  // selector bits for what register to pass to the alu
        regloadEnable,  // DEBUG: allows an arbitrary write to register
        regload,  // DEBUG: regloadEnable usurps input to regbank0
        readout_reg_selector,
        ram_out
    );
*/
    dual_port_ram ram_internal (
        /*
        input [(DATA_WIDTH-1):0] data_a, data_b,
        input [(ADDR_WIDTH-1):0] addr_a, addr_b,
        input we_a, we_b, clk,
        output reg [(DATA_WIDTH-1):0] q_a, q_b
        */
    );

    memory_fsm fsm (
        /*
        Take in dout
        Play with it
        Send it in through data and addr
        Use clock too
        */
    );

/*
    memory_fsm fsm (
        clock_real,
        reset_real,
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

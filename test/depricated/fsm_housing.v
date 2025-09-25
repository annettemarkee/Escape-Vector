// Housing tester to get the alu datapath and fsm on board for lab02
// Instantiates either ./fibonacci_fsm.v or ./arithmetic_logic_fsm.v

// FSM (in this state) needs to handle:
// - Reg bank
//   - Write
// - ALU opcode
// - Rs, Rd selection
// ~Clock~ (will just be here, not put into an fsm)
// - Reset


module fsm_housing (
    clock,
    reset,
    HEX0,
    HEX1,
    HEX2,
    HEX3
);

    // Clock
    input wire clock;
    input wire reset;

    wire clock_real;
    wire reset_real;

    assign clock_real = ~clock;
    assign reset_real = ~reset;

    // Debug data (for 7 segment display)
    output wire [6:0] HEX0;
    output wire [6:0] HEX1;
    output wire [6:0] HEX2;
    output wire [6:0] HEX3;

    wire [15:0] display;
    wire [ 3:0] readout_reg_selector;

    bch_to_sev_seg d0 (
        .bch(display[3:0]),
        .seven_seg(HEX0)
    );  // least significant 
    bch_to_sev_seg d1 (
        .bch(display[7:4]),
        .seven_seg(HEX1)
    );
    bch_to_sev_seg d2 (
        .bch(display[11:8]),
        .seven_seg(HEX2)
    );
    bch_to_sev_seg d3 (
        .bch(display[15:12]),
        .seven_seg(HEX3)
    );  // most significant

    wire [15:0] regEnable;
    wire [3:0] muxAsel;
    wire [3:0] muxBsel;

    // NOTE: 12 bits here, we truncate the bottom 4
    wire [11:0] opcode;

    wire flags_write_enable;

    // DEBUG
    wire regloadEnable;
    wire [15:0] regload;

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
        display
    );

    arithmetic_logic_fsm fsm (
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

endmodule

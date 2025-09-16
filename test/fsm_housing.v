// FSM (in this state) needs to handle:
// - Reg bank
//   - Write
// - ALU opcode
// - Rs, Rd selection
// ~Clock~ (will just be here, not put into an fsm)
// - Reset

module fsm_container (
    clock, 
    reset, 
    HEX0,
    HEX1,
    HEX2,
    HEX3,
);

    // Clock
    input wire clock;
    input wire reset;

    // Debug data (for 7 segment display)
    output reg [6:0] HEX0;
    output reg [6:0] HEX1;
    output reg [6:0] HEX2;
    output reg [6:0] HEX3;

    // Regester files
    output reg [15:0] regEnable;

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
        clock,
        reset,  // passed through to stateful components
        flags_write_enable,  // controls if the alu's flags output is written to flags register
        regEnable,  // selector bits for what register(s) to write to
        opcode,  // 12b opcode
        muxAsel,
        muxBsel,  // selector bits for what register to pass to the alu
        regloadEnable,  // DEBUG: allows an arbitrary write to register
        regload  // DEBUG: regloadEnable usurps input to regbank0
    );

    fibonacci_fsm fsm (
        clock,
        reset,
        flags_write_enable,
        regEnable,
        opcode,
        muxAsel,
        muxBsel,
        regloadEnable,
        regload,
        HEX0,
        HEX1,
        HEX2,
        HEX3
    );

endmodule

// Our cpu_top container module, just holds things, shouldent do math
// 2025_10_28

module cpu_top (
    input clock,
    input reset

    output [15:0] memory_port_a_in;
    input  [15:0] memory_port_a_out;
    output [15:0] memory_port_a_address;
    output        memory_port_a_enable;
);

    /* TOC:
    *  - FSM
    *  - PC
    *  - ALU
    *  - (?) Register
    *  - probably other intermediate stuffs
    */

    // FSM =====================================================================

    driver_fsm (
        .clock(clock),
        .reset(reset),
        .instruction(memory_port_a_out), // TODO: get from instruction register

        .pc_enable(pc_increment_enable),
        .regbank_enable(regbank_enable),

        .flags_enable(flags_write_enable),
        .ir_enable(ir_caputre_enable)
    )


    // PC ======================================================================

    wire program_counter_increment_enable;
    wire [15:0] program_counter_next_pc_offset;
    wire [15:0] current_pc;
    wire pc_increment_enable;
    wire flags_write_enable;

    // TODO: Repalce this with a mux so we can do load/store operations
    assign memory_port_a_address = current_pc;

    module program_counter (
        .clock(clock),
        .reset(reset),
        .increment_enable(pc_increment_enable),
        .next_pc_offset(),
        .current_pc()
    );

    // ALU_DATAPATH ============================================================

    module alu_datapath (
        .clk(clock),
        .reset(reset),
        .twelve_bit_opcode(memory_port_a_out[15:4]),  // 12b opcode (our format for the alu)
        .mux_a_selector(memory_port_a_out[3:0]), // selector bits for what registers to pass to the alu
        .mux_a_selector(memory_port_a_out[7:4]),
        .regbank_enable(regbank_enable),
        .flags_write_enable(flags_write_enable),

        // For when we break out alu_datapath
        //input flags_write_enable,  // controls if the alu's flags output is written to flags register
        //input [15:0] regenable,  // selector bits for what register(s) to write to
        //input pc_enable,
        //input ir_caputre_enable,
    );


endmodule

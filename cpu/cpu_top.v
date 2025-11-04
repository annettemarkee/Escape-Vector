// Our cpu_top container module, just holds things, shouldent do math
// 2025_10_28

module cpu_top (
    input clock,
    input reset,

    output [15:0] memory_port_a_in,
    input  [15:0] memory_port_a_out,
    output [15:0] memory_port_a_address,
    output        memory_port_a_enable,

    output [23:0] register_debug_data, // lsbs of 6 registers for debugging
    output [15:0] current_pc // for debugging

);

    /* TOC:
    *  - FSM
    *  - PC
    *  - ALU
    *  - (?) Register
    *  - probably other intermediate stuffs
    */

    // TEMP untill we get the like, next bit
    assign memory_port_a_enable = 1'b0; // no writes to mem

    // FSM =====================================================================

    wire pc_increment_enable;
    wire flags_write_enable;
    wire ir_capture_enable;
    wire [15:0] regbank_enable;

    reg dummy_mem_port_in = 0;
    assign memory_port_a_in = dummy_mem_port_in;

    driver_fsm driver_instance (
        .clock(clock),
        .reset(reset),
        .instruction(memory_port_a_out), // TODO: get from instruction register

        .pc_enable(pc_increment_enable),
        .regbank_enable(regbank_enable),

        .flags_enable(flags_write_enable),
        .ir_enable(ir_capture_enable)
    );


    // PC ======================================================================

    wire [15:0] program_counter_next_pc_offset;
    //wire [15:0] current_pc;


    // TODO: Repalce this with a mux so we can do load/store operations
    assign memory_port_a_address = current_pc;

    program_counter pc_instance (
        .clock(clock),
        .reset(reset),
        .increment_enable(pc_increment_enable),
        .next_pc_offset(0),
        .current_pc(current_pc)
    );

    // ALU_DATAPATH ============================================================

    alu_datapath alu_instance (
        .clk(clock),
        .reset(reset),
        .twelve_bit_opcode(memory_port_a_out[15:4]),  // 12b opcode (our format for the alu)
        .mux_a_selector(memory_port_a_out[3:0]), // selector bits for what registers to pass to the alu
        .mux_b_selector(memory_port_a_out[7:4]),
        .regbank_enable(regbank_enable),
        .flags_write_enable(flags_write_enable),

        .register_debug_data(register_debug_data)
    );


endmodule

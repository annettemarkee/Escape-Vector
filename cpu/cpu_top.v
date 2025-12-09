// Our cpu_top container module, just holds things, shouldent do math
// 2025_10_28

module cpu_top (
    input clock,
    input reset,

    output [15:0] memory_port_a_in,
    input  [15:0] memory_port_a_out,
    output [15:0] memory_port_a_address,
    output        memory_port_a_enable,
    input  [15:0] adc_data,
    input  [15:0] timer_data,

    output [15:0] register_debug_data,  // lsbs of 4 registers for debugging
    output [15:0] current_pc  // for debugging (erm actually we need this for memory addressing now)

);

    /* TOC:
    *  - FSM
    *  - PC
    *  - ALU
    *  - (?) Register
    *  - probably other intermediate stuffs
    */

    // FSM =====================================================================

    wire pc_increment_enable;
    wire flags_write_enable;
    wire ir_capture_enable;
    wire store_selector;
    wire pc_mux_sel;
    wire alu_mux_selector;
    wire alu_flags_mux_selector;
    wire adc_selector;
    wire timer_selector;
    wire [15:0] jump_value;
    wire [15:0] regbank_enable;
    wire [15:0] r_dest_data;
    wire [15:0] r_source_data;
    wire [15:0] instruction_register_output;

    wire [15:0] current_flags;


    assign memory_port_a_in = r_source_data;  // write data to memory from cpu

    driver_fsm driver_instance (
        .clock(clock),
        .reset(reset),
        .instruction(memory_port_a_out),  // not from instruction reg, very important

        .IR_value(instruction_register_output),

        .flags(current_flags),

        .pc_enable(pc_increment_enable),
        .regbank_enable(regbank_enable),
        .memory_port_a_enable(memory_port_a_enable),
        .pc_mux_sel(pc_mux_sel),
        .alu_flags_mux_selector(alu_flags_mux_selector),
        .adc_selector(adc_selector),
        .timer_selector(timer_selector),
        .flags_enable(flags_write_enable),
        .alu_mux_selector(alu_mux_selector),
        .ir_enable(ir_capture_enable),
        .store_selector_control(store_selector)
    );

    // Instruction Register ======================================================================
    register instruction_register (
        .D_in(memory_port_a_out),
        .wEnable(ir_capture_enable),
        .reset(reset),
        .clk(clock),
        .r(instruction_register_output)
    );

    // PC ======================================================================

    program_counter pc_instance (
        .clock(clock),
        .reset(reset),
        .increment_enable(pc_increment_enable),
        .pc_mux_sel(pc_mux_sel),
        .next_pc_offset(r_source_data),  // for jumps/branches
        .current_pc(current_pc)
    );


    // ALU_DATAPATH ============================================================

    alu_datapath alu_instance (
        .clk(clock),
        .reset(reset),
        .twelve_bit_opcode(instruction_register_output[15:4]),  // 12b opcode (our format for the alu)
        .mux_a_selector(instruction_register_output[3:0]), // selector bits for what registers to pass to the alu
        .mux_b_selector(instruction_register_output[7:4]),
        .alu_mux_selector(alu_mux_selector),
        .alu_flags_mux_selector(alu_flags_mux_selector),
        .data_from_memory(memory_port_a_out),
        .regbank_enable(regbank_enable),
        .flags_write_enable(flags_write_enable),
        .adc_selector(adc_selector),
        .adc_data(adc_data),
        .timer_selector(timer_selector),
        .timer_data(timer_data),

        .r_dest_data  (r_dest_data),
        .r_source_data(r_source_data),

        .flags_out(current_flags),

        .register_debug_data(register_debug_data)
    );

    // MEMORY INTERFACE ========================================================

    // mux for store instructions to write to memory vs cpu writes
    mux2_16 store_mux (
        .sel(store_selector),  // TODO: wire from cpu fsm
        .in0(current_pc),  // from cpu
        .in1(r_dest_data),  // from reg for store instructions
        .out(memory_port_a_address)
    );


endmodule

// ALU_DATAPATH Top level module for the main cpu
// - Instantiates Memory
// - Instantiates the pc counter
// - Instantiates all alu and alu pipeline components

module alu_datapath (
    input clk,
    input reset,  // passed through to stateful components
    input [11:0] opcode,  // 12b opcode
    input [3:0] muxAsel, // selector bits for what registers to pass to the alu
    input [3:0] muxBsel,

    // For when we break out alu_datapath
    //input flags_write_enable,  // controls if the alu's flags output is written to flags register
    //input [15:0] regenable,  // selector bits for what register(s) to write to
    //input pc_enable,
    //input ir_caputre_enable,
);
    // to be broken out when we separate out the files
    wire [15:0] reg_enable;
    wire flags_write_enable;
    wire pc_enable;
    wire ir_caputre_enable; // if the instruction register should grab the instruction

    /* TOC
    * - ALU and ALU datapath
    * - FSM Controller
    * - Main CPU components, ie memory/pc
    *     - PC
    *     - Main Memory
    * - External Peripherals
    *     - VGA
    */

    // ALU AND ALU DATAPATH ========================================================================

    wire [15:0] alu_bus_a;  // Connects output of muxA to alu.A
    wire [15:0] alu_bus_b;  // Connects output of muxB to alu.B
    wire [15:0] write_bus;  // Connects alu.C (output) to regbank0.alubus
    wire [15:0] new_flags;  // alu's flags output
    wire [15:0] current_flags;  // current state of the flags register
    // v Connects register outputs to muxA and muxB v
    wire [15:0] r0, r1, r2, r3, r4, r5, r6, r7, r8, r9, r10, r11, r12, r13, r14, r15;

    // Instantiate regbank
    regbank regbank0 (
        .clk(clk),
        .reset(reset),
        .ALUBus(write_bus),  // input for reg writes
        .regEnable(reg_enable),  // which registers to write to (16b input)
        .r0(r0),  .r1(r1),  .r2(r2),   .r3(r3),   .r4(r4),   .r5(r5),   .r6(r6),   .r7(r7),
        .r8(r8),  .r9(r9),  .r10(r10), .r11(r11), .r12(r12), .r13(r13), .r14(r14), .r15(r15)
    );

    // Selects register from regbank0, for ALU.A
    mux16_16 muxA (
        .sel([3:0]memory_port_a_out),   // 4 lsb from instruction
        .in0(r0), .in1(r1), .in2(r2),   .in3(r3),   .in4(r4),   .in5(r5),   .in6(r6),   .in7(r7),
        .in8(r8), .in9(r9), .in10(r10), .in11(r11), .in12(r12), .in13(r13), .in14(r14), .in15(r15),
        .out(alu_bus_a)
    );

    // Selects register from regbank0, for ALU.B
    mux16_16 muxB (
        .sel ([7:4]memory_port_a_out),   // 4b from instruction per our machine code format
        .in0(r0), .in1(r1), .in2(r2),   .in3(r3),   .in4(r4),   .in5(r5),   .in6(r6),   .in7(r7),
        .in8(r8), .in9(r9), .in10(r10), .in11(r11), .in12(r12), .in13(r13), .in14(r14), .in15(r15),
        .out (alu_bus_b)
    );

    // Stores flags register, verilog will just zero extend/truncate as needed
    register flags_reg (
        .D_in(new_flags),  // to be stored into register on clock edge if enable high
        .wEnable(flags_write_enable),
        .reset(reset),
        .clk(clk),
        .r(current_flags)
    );

    // Alu, actually does calculations
    alu alu_0 (
        .A(alu_bus_a),  // get A from muxA
        .B(alu_bus_b),  // get B from muxB
        .Cin(current_flags[0]),  // extract carry bit from flags reg
        .Opcode([15:4]memory_port_a_out),  // bit extract opcode from the 12b opcode format
        .C(write_bus),  // output of alu goes on the bus back to reg
        .Flags(new_flags)  // into the D-input of the flags register
    );


    // FSM CONTROLLER ==============================================================================

    driver_fsm (
        .clock(clk), // :(         autopair no likey)
        .reset(reset),
        .instruction(memory_port_a_out),

        .pc_enable(pc_enable),
        .reg_enable(reg_enable),
        .flags_enable(flags_write_enable),
        .ir_enable(ir_caputre_enable)
    )


    // MAIN CPU COMPONENTS (MEM AND PC) ============================================================

    // MEMORY --------------------------------------------------------------------------------------

    // memory wires
    wire memory_port_a_enable, memory_port_a_out;

    // Instantiate main memory block
    dual_port_ram main_memory (
        .data_in_a(),
        .data_in_b(16'd0),
        .addr_a(pc_out),
        .addr_b(16'd0),
        .we_a(memory_port_a_enable),
        .we_b(16'd0),
        .clk(clk),
        .data_out_a(memory_port_a_out),
        .data_out_b(16'd0)
    );

    // PC ------------------------------------------------------------------------------------------

    // PC is mostly controlled by pc_enable, but we'll need to come up with a way to tell it more
    // complicated things. Could be worth having a 2b/4state control wire for nop, increment,
    // load/etc, then packing it all into one module that takes in from instruction register and the
    // control signal, and outputs the current pc. -- That would be nicest imp

    // wire pc_mux_sel; // TODO: implement the pc operation types, we only have enable hooked up
    //                               currently

    // pc wires
    wire [15:0] pc_out, pc_adder_to_mux, pc_plus_k_to_mux, pc_mux_out;

    // adder for pc
    adder16 pc_plus_one (
        .a(pc_out),
        .b(16'd1),
        .sum(pc_adder_to_mux),
    );

    // adder16 pc_plus_k (
    //     .a(pc_adder),
    //     .b(),
    //     .sum(pc_plus_k_to_mux),
    // );

    // mux2_1 pc_mux_one(
    //     .a(pc_adder_to_mux),
    //     .b(pc_plus_k_to_mux),
    //     .sel(pc_mux_sel),
    //     .out(pc_mux_out)
    // );

    program_counter pc_reg (
        .clk(clk),
        .reset(reset),
        .next_pc(pc_adder_to_mux),
        .enable(pc_enable),
        .pc(pc_out)
    );

    // EXTERNAL PERIPHERALS ========================================================================

    // VGA -----------------------------------------------------------------------------------------

endmodule

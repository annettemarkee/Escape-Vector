// ALU_DATAPATH Top level module for the main cpu
// - Instantiates Memory
// - Instantiates the pc counter
// - Instantiates all alu and alu pipeline components

module alu_datapath (
    input clk,
    input reset, // passed through to stateful components

    // ALU_MUX signals
    input alu_mux_selector,
    input alu_flags_mux_selector,
    input [15:0] data_from_memory,

    input [ 3:0] mux_a_selector,
    input [ 3:0] mux_b_selector,
    input [11:0] twelve_bit_opcode,

    input [15:0] regbank_enable,  // selector bits for what register(s) to write to
    input flags_write_enable,  // controls if the alu's flags output is written to flags registe

    input [15:0] adc_data,
    input adc_selector,

    input [15:0] timer_data,
    input timer_selector,

    output [15:0] r_dest_data,
    output [15:0] r_source_data,

    output [15:0] flags_out,

    output [15:0] register_debug_data

);

    // ALU AND ALU DATAPATH ========================================================================

    wire [15:0] alu_bus_a;  // Connects output of muxA to alu.A
    wire [15:0] alu_bus_b;  // Connects output of muxB to alu.B
    wire [15:0] write_bus;  // Connects alu.C (output) to regbank0.alubus

    wire [15:0] inter_write_bus;  // Connects alu.C (output) to regbank0.alubus

    wire [15:0] alu_memory_mux_ouput;  // alu memory mux output
    wire [15:0] flags_alu_mux_output;
    wire [15:0] alu_output;  // Output from the ALU
    wire [15:0] new_flags;  // alu's flags output
    wire [15:0] current_flags;  // current state of the flags register
    wire [15:0] r0, r1, r2, r3, r4, r5, r6, r7, r8, r9, r10, r11, r12, r13, r14, r15; // one per reg

    // Debug readout, first four bits of the first 6 registers
    //wire register_debug_data;
    assign register_debug_data = {r3[3:0], r2[3:0], r1[3:0], r0[3:0]};

    // assign the flags to output
    assign flags_out = current_flags;

    // assign the output from our mux's to send to memory
    assign r_dest_data = alu_bus_b;
    assign r_source_data = alu_bus_a;

    // Instantiate regbank
    regbank regbank0 (
        .clk(clk),
        .reset(reset),
        .ALUBus(write_bus),  // input for reg writes
        .regEnable(regbank_enable),  // which registers to write to (16b input)
        .r0(r0),
        .r1(r1),
        .r2(r2),
        .r3(r3),
        .r4(r4),
        .r5(r5),
        .r6(r6),
        .r7(r7),
        .r8(r8),
        .r9(r9),
        .r10(r10),
        .r11(r11),
        .r12(r12),
        .r13(r13),
        .r14(r14),
        .r15(r15)
    );

    // Selects register from regbank0, for ALU.A
    mux16_16 muxA (
        .sel (mux_a_selector),  // 4 lsb from instruction
        .in0 (r0),
        .in1 (r1),
        .in2 (r2),
        .in3 (r3),
        .in4 (r4),
        .in5 (r5),
        .in6 (r6),
        .in7 (r7),
        .in8 (r8),
        .in9 (r9),
        .in10(r10),
        .in11(r11),
        .in12(r12),
        .in13(r13),
        .in14(r14),
        .in15(r15),
        .out (alu_bus_a)
    );

    // Selects register from regbank0, for ALU.B
    mux16_16 muxB (
        .sel (mux_b_selector),  // 4b from instruction per our machine code format
        .in0 (r0),
        .in1 (r1),
        .in2 (r2),
        .in3 (r3),
        .in4 (r4),
        .in5 (r5),
        .in6 (r6),
        .in7 (r7),
        .in8 (r8),
        .in9 (r9),
        .in10(r10),
        .in11(r11),
        .in12(r12),
        .in13(r13),
        .in14(r14),
        .in15(r15),
        .out (alu_bus_b)
    );

    // Selects between the ALU ouput or the Output of memeory
    mux2_16 alu_memory_mux (
        .sel(alu_mux_selector),
        .in0(alu_output),
        .in1(data_from_memory),
        .out(alu_memory_mux_ouput)
    );

    // selects betwen alu_memory mux or the flags register for writing to regbank
    mux2_16 alu_flags_mux (
        .sel(alu_flags_mux_selector),
        .in0(alu_memory_mux_ouput),
        .in1(current_flags),
        .out(flags_alu_mux_output)
    );

    mux2_16 adc_into_reg_mux (
        .sel(adc_selector),
        .in0(flags_alu_mux_output),
        .in1(adc_data),
        .out(inter_write_bus)
    );

    mux2_16 timer_into_reg_mux (
        .sel(timer_selector),
        .in0(inter_write_bus),
        .in1(timer_data),
        .out(write_bus)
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
        .A_in(alu_bus_a),  // get A from muxA
        .B_in(alu_bus_b),  // get B from muxB
        .Cin(current_flags[0]),  // extract carry bit from flags reg
        .Opcode(twelve_bit_opcode),  // bit extract opcode from the 12b opcode format
        .C(alu_output),  // output of alu goes on the bus back to reg
        .Flags(new_flags)  // into the D-input of the flags register
    );


endmodule

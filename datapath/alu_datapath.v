module alu_datapath (
    input clk,
    input reset,  // passed through to stateful components
    input flags_write_enable,  // controls if the alu's flags output is written to flags register
    input [15:0] regEnable,  // selector bits for what register(s) to write to
    input [11:0] opcode,  // 12b opcode
    input [3:0] muxAsel,
    muxBsel,  // selector bits for what register to pass to the alu
    input regloadEnable,  // DEBUG: allows an arbitrary write to register
    input [15:0] regload,  // DEBUG: regloadEnable usurps input to regbank0
    input [3:0] debug_reg_readout_selector,  // DEBUG: A way to get data out to show on a display
    output [15:0] debug_reg_readout_data
);

    wire [15:0] alu_bus_a;  // Connects output of muxA to alu.A
    wire [15:0] alu_bus_b;  // Connects output of muxB to alu.B
    wire [15:0] write_bus_a;  // Connects alu.C (output) to regload_mux
    wire [15:0] write_bus_b;  // Connects regloadmux to regbank0.alubus
    wire [15:0] new_flags;  // alu's flags output
    wire [15:0] current_flags;  // current state of the flags register
    // v Connects register outputs to muxA and muxB
    wire [15:0] r0, r1, r2, r3, r4, r5, r6, r7, r8, r9, r10, r11, r12, r13, r14, r15;

    regbank regbank0 (
        .clk(clk),
        .reset(reset),
        .ALUBus(write_bus_b),  // input for reg writes
        .regEnable(regEnable),  // which registers to write to (16b input)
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
        .sel (muxAsel),   // a 4b wide input
        .out (alu_bus_a)
    );

    // Selects register from regbank0, for ALU.B
    mux16_16 muxB (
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
        .sel (muxBsel),   // a 4b wide input
        .out (alu_bus_b)
    );

    // Selects register from regbank0, for debug output
    mux16_16 mux_debug_readout (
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
        .sel (debug_reg_readout_selector),
        .out (debug_reg_readout_data)
    );

    // Overrides the write bus to write external input directly to register
    mux2_16 mux_write_bus_override (
        .in0(write_bus_a),  // from alu
        .in1(regload),  // from external
        .sel(regloadEnable),  // from external
        .out(write_bus_b)  // to regbank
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
        .A(alu_bus_a),  // get input from muxA
        .B(alu_bus_b),  // get B from muxB
        .Cin(current_flags[0]),  // extract carry bit from flags reg
        .Opcode(opcode),  // bit extract opcode from the 12b opcode format
        .C(write_bus_a),  // output of alu goes on the bus back to reg
        .Flags(new_flags)  // into the D-input of the flags register
    );

endmodule

module alu_datapath(
    input clk, reset,
    input [15:0] regEnable,
    input [11:0] registersLoc
);


wire [15:0] alu_bus_a, alu_bus_b, write_bus;
// TODO: should decode this at some point
wire [3:0] src, dst;
wire [9:0] flags;
wire r0, r1, r2, r3, r4, r5, r6, r7, r8, r9, r10, r11, r12, r13, r14, r15;

regbank regbank0(
    .clk(clk),
    .reset(reset),
    .ALUBus(write_bus),
    .regEnable(regEnable),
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

mux16_1 mux0(
    .in0(r0),
    .in1(r1),
    .in2(r2),
    .in3(r3),
    .in4(r4),
    .in5(r5),
    .in6(r6),
    .in7(r7),
    .in8(r8),
    .in9(r9),
    .in10(r10),
    .in11(r11),
    .in12(r12),
    .in13(r13),
    .in14(r14),
    .in15(r15),
    .sel(srs),
    .out(alu_bus_a)
);

mux16_1 mux1(
    .in0(r0),
    .in1(r1),
    .in2(r2),
    .in3(r3),
    .in4(r4),
    .in5(r5),
    .in6(r6),
    .in7(r7),
    .in8(r8),
    .in9(r9),
    .in10(r10),
    .in11(r11),
    .in12(r12),
    .in13(r13),
    .in14(r14),
    .in15(r15),
    .sel(dst),
    .out(alu_bus_b)
);


alu alu_0(
    .A(alu_bus_a),
    .B(alu_bus_b),
    .Cin(carry),
    .Opcode(operation),
    .C(out),
    .Flags(flags)
);

endmodule

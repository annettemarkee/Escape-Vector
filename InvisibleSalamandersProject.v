module InvisibleSalamandersProject (
    A,
    B,
    Opcode,
    C,
    Flags
);
    input [3:0] A, B;
    input [1:0] Opcode;
    output wire [3:0] C;
    output wire [4:0] Flags;

    // This is currently set up to just length extend A,B,C,Flags, is that
    // desirable?

    alu thealu (
        .A(A),
        .B(B),
        .C(C),
        .Opcode(Opcode),
        .Flags(Flags)
    );
endmodule

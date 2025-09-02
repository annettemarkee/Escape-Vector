module alu_test();

    // Set up our inputs to the alu, to be manipluated during the testbench
    // Using A,B -> C (+ Flags) naming from InvSalProj.v template, feel free
    // to change
    reg [15:0] A, B;
    reg [7:0] Opcode;
    wire [15:0] Flags;
    wire [15:0] C;

    // Flags: PSR register, we're implementing the marked registers
    // 15-12 11 10 09 08 07 06 05 04 03 02 01 00
    // RES   I   P  E  0  N  Z  F  0  0  L  T  C
    //                    ^  ^  ^        ^     ^

    // Instantiate our Unit Under Test, The alu
    alu uut0(.A(A), .B(B), .C(C), .Opcode(Opcode), .Flags(Flags));

    // To test
    // - TODO: should we check that the reserved section is just zero?
    // - Un-implemented registers should not be touched (just make them zero?)
    // - Implemented flags are set correctly for all implemented operations
    // - All implemented operations return the expected numerical result

    // TODO: How much of the PSR register is the alu's problem? should we
    // hardcode a mask somewhere else? should the alu take in the current
    // state of the PSR reg?

    // State for loops in code section
    integer i;
    reg [15:0] C_Target;
    reg [15:0] Flags_Target;

    // Code for the testbench
    initial begin

        // TODO: Write a fake alu which will just return a set flags and
        // opcode, to test these tests (make sure I'm not writing verilog
        // wrong somehow)

        // TODO:
        // - ( ) ADD    = 8'b0000_0000;
        // - (X) ADDU   = 8'b0000_0001;
        // - ( ) ADDC   = 8'b0000_0010;
        // - ( ) ADDCU  = 8'b0000_0011;
        // - ( ) SUB    = 8'b0000_0101;
        // - ( ) CMP    = 8'b0000_0110;
        // - ( ) CMPU   = 8'b0000_0111;
        // - ( ) AND    = 8'b0000_1000;
        // - ( ) OR     = 8'b0000_1001;
        // - ( ) XOR    = 8'b0000_1010;
        // - ( ) NOT    = 8'b0000_1011;
        // - ( ) LSH    = 8'b0000_1100;
        // - ( ) ASH    = 8'b0000_1101;
        // - ( ) NOP    = 8'b0000_1110;
        // - ( ) ADDI   = 8'b0001_xxxx;
        // - ( ) ADDUI  = 8'b0010_xxxx;
        // - ( ) ADDCI  = 8'b0011_xxxx;
        // - ( ) ADDCUI = 8'b0100_xxxx;
        // - ( ) SUBI   = 8'b0101_xxxx;
        // - ( ) CMPI   = 8'b0110_xxxx;
        // - ( ) CMPUI  = 8'b0111_xxxx;
        // - ( ) LSHI   = 8'b1000_xxxx;
        // - ( ) ASHI   = 8'b1001_xxxx;

        // ADDU test 0001: Zero identity ---------------------------------------
        // 0 + 0 = 0

        A =      'b0000000000000000; // 0
        B =      'b0000000000000000; // 0
        Opcode = 'b00000001; //ADDU

        // TODO: Do we need these?
        #1; // Delay

        // Check the returned value
        C_Target = 'b0000000000000000;
        if (C != C_Target) begin
            $display("ADDU test 0001 failed, C: Expected %b, Got: %b",
                C_Target, C);
        end

        // Check the part of the flags register we care about ([11:0])
        Flags_Target = 'b000001000000;
        // |                 ▲▲▲  ▲ ▲
        // |                 │││  │ └─── [0] C Carry: 1 if carried/borrowed
        // |                 │││  └───── [2] L Low: Rdest < Rsrc, unsigned only
        // |                 ││└──────── [5] F Flag/Overflow: arithmetic only
        // |                 │└───────── [6] Z Zero: If C is zero
        // |                 └────────── [7] N Negative: Rdst > Rsrc signed only
        if (Flags[11:0] == Flags_Target) begin
            $display("ADDU test 0001 failed, Flags: Expected: %b, Got: %b",
                Flags_Target, Flags);
        end


        // ADDU test 0002: Zero plus one ---------------------------------------
        // 0 + 1 = 1

        A =      'b0000000000000000; // 0
        B =      'b0000000000000001; // 1
        Opcode = 'b00000001; //ADDU

        #1; // Delay

        // Check the returned value
        C_Target = 'b0000000000000001; // 1
        if (C != C_Target) begin
            $display("ADDU test 0002 failed, C: Expected %b, Got: %b",
                C_Target, C);
        end

        // Check the part of the flags register we care about ([11:0])
        Flags_Target = 'b000000000000;
        // |                 ▲▲▲  ▲ ▲
        // |                 │││  │ └─── [0] C Carry: 1 if carried/borrowed
        // |                 │││  └───── [2] L Low: Rdest < Rsrc, unsigned only
        // |                 ││└──────── [5] F Flag/Overflow: arithmetic only
        // |                 │└───────── [6] Z Zero: If C is zero
        // |                 └────────── [7] N Negative: Rdst > Rsrc signed only
        if (Flags[11:0] == Flags_Target) begin
            $display("ADDU test 0002 failed, Flags: Expected: %b, Got: %b",
                Flags_Target, Flags);
        end


        // ADDU test 0003: Big addition ----------------------------------------
        // 26997 + 38247 = 65244 -- In qalc we trust

        A =      'b0110100101110101; // 26997
        B =      'b1001010101100111; // 38247
        Opcode = 'b00000001; //ADDU

        #1; // Delay

        // Check the returned value
        C_Target = 'b1111111011011100; // 65244
        // |                 ▲▲▲  ▲ ▲
        // |                 │││  │ └─── [0] C Carry: 1 if carried/borrowed
        // |                 │││  └───── [2] L Low: Rdest < Rsrc, unsigned only
        // |                 ││└──────── [5] F Flag/Overflow: arithmetic only
        // |                 │└───────── [6] Z Zero: If C is zero
        // |                 └────────── [7] N Negative: Rdst > Rsrc signed only
        if (C != C_Target) begin
            $display("ADDU test 0003 failed, C: Expected %b, Got: %b",
                C_Target, C);
        end

        // Check the part of the flags register we care about ([11:0])
        Flags_Target = 'b000000000000;
        // |                 ▲▲▲  ▲ ▲
        // |                 │││  │ └─── [0] C Carry: 1 if carried/borrowed
        // |                 │││  └───── [2] L Low: Rdest < Rsrc, unsigned only
        // |                 ││└──────── [5] F Flag/Overflow: arithmetic only
        // |                 │└───────── [6] Z Zero: If C is zero
        // |                 └────────── [7] N Negative: Rdst > Rsrc signed only
        if (Flags[11:0] == Flags_Target) begin
            $display("ADDU test 0003 failed, Flags: Expected: %b, Got: %b",
                Flags_Target, Flags);
        end


        // ADDU test 0004: Overflowing addition, back to zero ------------------
        // 38314 + 27222 = 0

        A =      'b1001010110101010; // 38314
        B =      'b0110101001010110; // 27222
        Opcode = 'b00000001; //ADDU

        #1; // Delay

        // Check the returned value
        C_Target = 'b0000000000000000; // 0
        if (C != C_Target) begin
            $display("ADDU test 0004 failed, C: Expected %b, Got: %b",
                C_Target, C);
        end

        // Check the part of the flags register we care about ([11:0])
        Flags_Target = 'b000001100001;
        // |                 ▲▲▲  ▲ ▲
        // |                 │││  │ └─── [0] C Carry: 1 if carried/borrowed
        // |                 │││  └───── [2] L Low: Rdest < Rsrc, unsigned only
        // |                 ││└──────── [5] F Flag/Overflow: arithmetic only
        // |                 │└───────── [6] Z Zero: If C is zero
        // |                 └────────── [7] N Negative: Rdst > Rsrc signed only
        if (Flags[11:0] == Flags_Target) begin
            $display("ADDU test 0004 failed, Flags: Expected: %b, Got: %b",
                Flags_Target, Flags);
        end


        // ADDU test 0005: Overflowing addition, Lands above zero --------------
        // 44373 + 62939 = 107312 = 41777

        A =      'b1010110101010101; // 44373
        B =      'b1111010111011011; // 62939
        Opcode = 'b00000001; //ADDU

        #1; // Delay

        // Check the returned value
        C_Target = 'b1010001100110001; // 41777
        if (C != C_Target) begin
            $display("ADDU test 0005 failed, C: Expected %b, Got: %b",
                C_Target, C);
        end

        // Check the part of the flags register we care about ([11:0])
        Flags_Target = 'b000000100001;
        // |                 ▲▲▲  ▲ ▲
        // |                 │││  │ └─── [0] C Carry: 1 if carried/borrowed
        // |                 │││  └───── [2] L Low: Rdest < Rsrc, unsigned only
        // |                 ││└──────── [5] F Flag/Overflow: arithmetic only
        // |                 │└───────── [6] Z Zero: If C is zero
        // |                 └────────── [7] N Negative: Rdst > Rsrc signed only
        if (Flags[11:0] == Flags_Target) begin
            $display("ADDU test 0005 failed, Flags: Expected: %b, Got: %b",
                Flags_Target, Flags);
        end


    end
endmodule

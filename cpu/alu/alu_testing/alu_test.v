// ALU_Test used in lab01. To be maintained for regression testing, and as it's
// standalone (only instantiates alu.v) it's easy to maintain

module alu_test ();

    `include "../../constants.vinc"

    // Set up our inputs to the alu, to be manipluated during the testbench
    // Using A,B -> C (+ Flags) naming from InvSalProj.v template, feel free
    // to change
    reg [15:0] A, B;
    reg  [11:0] Opcode;
    reg  [ 0:0] Cin;
    wire [15:0] Flags;
    wire [15:0] C;

    // Instantiate ALU for testing
    alu uut0 (
        .A_in(A),
        .B_in(B),
        .C(C),
        .Opcode(Opcode),
        .Flags(Flags),
        .Cin(Cin)
    );

    // Flags: PSR register, we're implementing the marked registers
    // 15-12 11 10 09 08 07 06 05 04 03 02 01 00
    // RES   I   P  E  0  N  Z  F  0  0  L  T  C
    //                    ^  ^  ^        ^     ^

    // Immediate is: ((opcode & 'b1111) < 4) | ()

    // To test
    // - TODO: should we check that the reserved section is just zero?
    // - Un-implemented registers should not be touched (just make them zero?)
    // - Implemented flags are set correctly for all implemented operations
    // - All implemented operations return the expected numerical result

    // Targets for comparsion within tests, makes the test boilerplate cleaner
    reg [15:0] C_Target;
    reg [15:0] Flags_Target;

    // Function to run a basic alu test within a single line, written to compact
    // the test suite, and reduce boiler plate. Just instantiates an alu and
    // will check that the Flags and C returned match the target provided
    // Does not return, Will $display if a discrepency is found. This is for
    // simulation only.
    function automatic [0:0] Alu_unit_test;
        input [15:0] TestSectionIndex;
        input [15:0] TestIndex;
        input [15:0] C_Recieved;
        input [15:0] C_Target;
        input [15:0] Flags_Recieved;
        input [15:0] Flags_Target;

        begin
            // Just return 1 if the test failed.
            Alu_unit_test = 0;

            if (C_Recieved != C_Target) begin
                $display("Test %d.%d failed, C: Expected %b, Got: %b", TestSectionIndex, TestIndex,
                         C_Target, C_Recieved);
                Alu_unit_test = 1;
            end

            if (Flags_Recieved != Flags_Target) begin
                $display("Test %d.%d failed, Flags: Expected: %b, Got: %b", TestSectionIndex,
                         TestIndex, Flags_Target, Flags);
                Alu_unit_test = 1;
            end

        end
    endfunction

    // Make a temp variable so that verilog doesnt hate us for discarding the
    // function return
    reg tmp;

    // Code for the testbench
    initial begin

        // TODO:
        // - (x) ADD    = 8'b0000_0000; 1
        // - (x) ADDU   = 8'b0000_0001; 2
        // - (x) ADDC   = 8'b0000_0010; 3
        // - (x) ADDCU  = 8'b0000_0011; 4
        // - (x) SUB    = 8'b0000_0101; 5
        // - (x) CMP    = 8'b0000_0110; 6
        // - (_) CMPU   = 8'b0000_0111; 7  // Deleted, is nonsensical op
        // - (x) AND    = 8'b0000_1000; 8
        // - (x) OR     = 8'b0000_1001; 9
        // - (x) XOR    = 8'b0000_1010; 10
        // - (x) NOT    = 8'b0000_1011; 11
        // - (x) LSH    = 8'b0000_1100; 12
        // - (x) ASH    = 8'b0000_1101; 13
        // - (x) NOP    = 8'b0000_1110; 14
        // - (x) ADDI   = 8'b0001_xxxx; 15
        // - (x) ADDUI  = 8'b0010_xxxx; 16
        // - (x) ADDCI  = 8'b0011_xxxx; 17
        // - (x) ADDCUI = 8'b0100_xxxx; 18
        // - (x) SUBI   = 8'b0101_xxxx; 19
        // - (x) CMPI   = 8'b0110_xxxx; 20
        // - (x) CMPUI  = 8'b0111_xxxx; 21
        // - (x) LSHI   = 8'b1000_xxxx; 22
        // - (x) ASHI   = 8'b1001_xxxx; 23

        // Flags (For reference)
        // [0] C Carry: 1 if carried/borrowed
        // [2] L Low: Rdest < Rsrc, always adjudicated as if unsigned
        // [5] F Flag/Overflow: arithmetic only, signed and unsigned
        // [6] Z Zero: If C is zero
        // [7] N Negative: Rdst > Rsrc signed only

        // Zero everything beforehand in case
        assign A = 'b0000000000000000;
        assign B = 'b0000000000000000;
        assign Cin = 'b0;
        assign Opcode = OP_ADD;


        // ---------------
        // ADD (1)
        // ---------------

        assign A = 'b0000000000000000;
        assign B = 'b0000000000000000;
        assign Opcode = OP_ADD;
        #1;
        tmp = Alu_unit_test('d001, 'd001, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign A = 'd10;
        assign B = 'd10;
        assign Opcode = OP_ADD;
        #1;
        tmp = Alu_unit_test('d001, 'd002, C, 'd20, Flags, FLAG_NONE);

        assign A = 'd10;
        assign B = 'd20;
        assign Opcode = OP_ADD;
        #1;
        tmp = Alu_unit_test('d001, 'd003, C, 'd30, Flags, FLAG_NONE);

        assign A = 'd20;
        assign B = 'd30;
        assign Opcode = OP_ADD;
        #1;
        tmp = Alu_unit_test('d001, 'd004, C, 'd50, Flags, FLAG_NONE);

        // Signed, so we don't return the carry flag.
        assign A = -'d20;
        assign B = 'd30;
        assign Opcode = OP_ADD;
        #1;
        tmp = Alu_unit_test('d001, 'd005, C, 'd10, Flags, FLAG_NONE);

        // Signed overflow
        assign A = 'b0111111111111111;
        assign B = 'b0111111111111111;
        assign Opcode = OP_ADD;
        #1;
        tmp = Alu_unit_test('d001, 'd006, C, 'b1111111111111110, Flags, FLAG_OVERFLOW);

        // Negative number
        assign A = -'d20;
        assign B = -'d30;
        assign Opcode = OP_ADD;
        #1;
        tmp = Alu_unit_test('d001, 'd007, C, -'d50, Flags, FLAG_NONE);

        // ---------------
        // ADDU (2)
        // ---------------

        // ADDU test 0001: `0 + 0 = 0` [-Z-__-_-] Zero Identity ------------------------------------
        assign A = 'b0000000000000000;
        assign B = 'b0000000000000000;
        assign Opcode = OP_ADDU;
        #1;
        tmp = Alu_unit_test('d002, 'd001, C, 'b0000000000000000, Flags, FLAG_NONE);

        // ADDU test 0002: `0 + 1 = 1` [---__-_-] Zero plus one ------------------------------------
        assign A = 'b0000000000000000;
        assign B = 'b0000000000000001;
        assign Opcode = OP_ADDU;
        #1;
        tmp = Alu_unit_test('d002, 'd002, C, 'b0000000000000001, Flags, FLAG_NONE);

        // ADDU test 0003: `26997 + 38247 = 65244` [N--__-_-] Big addition -------------------------
        assign A = 'b0110100101110101;
        assign B = 'b1001010101100111;
        assign Opcode = OP_ADDU;
        #1;
        tmp = Alu_unit_test('d002, 'd003, C, 'b1111111011011100, Flags, FLAG_NONE);

        // ADDU test 0004: `38314 + 27222 = 0` [-Z-__-_C] Overflow to zero -------------------------
        assign A = 'b1001010110101010;
        assign B = 'b0110101001010110;
        assign Opcode = OP_ADDU;
        #1;
        tmp = Alu_unit_test('d002, 'd004, C, 'b0000000000000000, Flags, FLAG_CARRY);

        // ADDU test 0005: `44373 + 62939 = 107312 = 41777` [N--__-_C] Overflow past zero ----------
        assign A = 'b1010110101010101;
        assign B = 'b1111010111011011;
        assign Opcode = OP_ADDU;
        #1;
        tmp = Alu_unit_test('d002, 'd005, C, 'b1010001100110000, Flags, FLAG_CARRY);

        // Unsigned, so we get carry.
        assign A = -'d20;
        assign B = 'd30;
        assign Opcode = OP_ADDU;
        #1;
        tmp = Alu_unit_test('d002, 'd006, C, 'd10, Flags, FLAG_CARRY);

        // Signed overflow, we don't care cause unsigned
        assign A = 'b0111111111111111;
        assign B = 'b0111111111111111;
        assign Opcode = OP_ADDU;
        #1;
        tmp = Alu_unit_test('d002, 'd007, C, 'b1111111111111110, Flags, FLAG_NONE);

        // ---------------
        // ADDC (3)
        // ---------------

        assign A = 'b0000000000000000;
        assign B = 'b0000000000000000;
        assign Cin = 0;
        assign Opcode = OP_ADDC;
        #1;
        tmp = Alu_unit_test('d003, 'd001, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign A = 'b0000000000000000;
        assign B = 'b0000000000000000;
        assign Cin = 1;
        assign Opcode = OP_ADDC;
        #1;
        tmp = Alu_unit_test('d003, 'd002, C, 'b0000000000000001, Flags, FLAG_NONE);

        assign A = 'b0101010001111010;
        assign B = 'b0011110011101110;
        assign Cin = 0;
        assign Opcode = OP_ADDC;
        #1;
        tmp = Alu_unit_test('d003, 'd003, C, 'b1001000101101000, Flags, FLAG_OVERFLOW);

        // add signed
        assign A = -'d40;
        assign B = 'd15;
        assign Cin = 0;
        assign Opcode = OP_ADDC;
        #1;
        tmp = Alu_unit_test('d003, 'd004, C, -'d25, Flags, FLAG_NONE);
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d003, 'd005, C, -'d24, Flags, FLAG_NONE);

        // 32767 + 0 -- right on edge of overflow
        assign A = 'b0111111111111111;
        assign B = 'b0000000000000000;
        assign Cin = 0;
        assign Opcode = OP_ADDC;
        #1;
        tmp = Alu_unit_test('d003, 'd006, C, 'b0111111111111111, Flags, FLAG_NONE);
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d003, 'd007, C, 'b1000000000000000, Flags, FLAG_OVERFLOW);

        // 16384 + 16383 -- right on edge of overflow
        assign A = 'b0100000000000000;
        assign B = 'b0011111111111111;
        assign Cin = 0;
        assign Opcode = OP_ADDC;
        #1;
        tmp = Alu_unit_test('d003, 'd008, C, 'b0111111111111111, Flags, FLAG_NONE);
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d003, 'd009, C, 'b1000000000000000, Flags, FLAG_OVERFLOW);

        // ---------------
        // ADDCU (4)
        // ---------------

        assign A = 'b0000000000000000;
        assign B = 'b0000000000000000;
        assign Opcode = OP_ADDCU;
        assign Cin = 0;
        #1;
        tmp = Alu_unit_test('d004, 'd001, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign A = 'b0000000000000000;
        assign B = 'b0000000000000000;
        assign Opcode = OP_ADDCU;
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d004, 'd002, C, 'b0000000000000001, Flags, FLAG_NONE);

        assign A = 'b0000000000000000;
        assign B = 'b0000000000000001;
        assign Opcode = OP_ADDCU;
        assign Cin = 0;
        #1;
        tmp = Alu_unit_test('d004, 'd003, C, 'b0000000000000001, Flags, FLAG_NONE);

        assign A = 'b0000000000000000;
        assign B = 'b0000000000000001;
        assign Opcode = OP_ADDCU;
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d004, 'd004, C, 'b0000000000000010, Flags, FLAG_NONE);

        assign A = 'b0110100101110101;
        assign B = 'b1001010101100111;
        assign Opcode = OP_ADDCU;
        assign Cin = 0;
        #1;
        tmp = Alu_unit_test('d004, 'd005, C, 'b1111111011011100, Flags, FLAG_NONE);

        assign A = 'b0110100101110101;
        assign B = 'b1001010101100111;
        assign Opcode = OP_ADDCU;
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d004, 'd006, C, 'b1111111011011101, Flags, FLAG_NONE);

        assign A = 'b1001010110101010;
        assign B = 'b0110101001010101;
        assign Opcode = OP_ADDCU;
        assign Cin = 0;
        #1;
        tmp = Alu_unit_test('d004, 'd007, C, 'b1111111111111111, Flags, FLAG_NONE);

        assign A = 'b1001010110101010;
        assign B = 'b0110101001010101;
        assign Opcode = OP_ADDCU;
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d004, 'd008, C, 'b0000000000000000, Flags, FLAG_CARRY);

        assign A = 'b1001010110101010;
        assign B = 'b0110101001010110;
        assign Opcode = OP_ADDCU;
        assign Cin = 0;
        #1;
        tmp = Alu_unit_test('d004, 'd009, C, 'b0000000000000000, Flags, FLAG_CARRY);

        assign A = 'b1001010110101010;
        assign B = 'b0110101001010110;
        assign Opcode = OP_ADDCU;
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d004, 'd010, C, 'b0000000000000001, Flags, FLAG_CARRY);

        assign A = 'b1001010110101010;
        assign B = 'b0110101001010101;
        assign Opcode = OP_ADDCU;
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d004, 'd011, C, 'b0000000000000000, Flags, FLAG_CARRY);

        assign A = 'b1010110101010101;
        assign B = 'b1111010111011011;
        assign Opcode = OP_ADDCU;
        assign Cin = 0;
        #1;
        tmp = Alu_unit_test('d004, 'd012, C, 'b1010001100110000, Flags, FLAG_CARRY);

        assign A = 'b1010110101010101;
        assign B = 'b1111010111011011;
        assign Opcode = OP_ADDCU;
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d004, 'd013, C, 'b1010001100110001, Flags, FLAG_CARRY);

        assign A = 'b1111111111111110;
        assign B = 'b0000000000000001;
        assign Opcode = OP_ADDCU;
        assign Cin = 0;
        #1;
        tmp = Alu_unit_test('d004, 'd014, C, 'b1111111111111111, Flags, FLAG_NONE);

        assign A = 'b1111111111111110;
        assign B = 'b0000000000000001;
        assign Opcode = OP_ADDCU;
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d004, 'd015, C, 'b0000000000000000, Flags, FLAG_CARRY);

        // Signed overflow, we don't care cause unsigned
        assign A = 'b0111111111111111;
        assign B = 'b0111111111111111;
        assign Opcode = OP_ADDCU;
        assign Cin = 0;
        #1;
        tmp = Alu_unit_test('d004, 'd016, C, 'b1111111111111110, Flags, FLAG_NONE);

        assign A = 'b0111111111111111;
        assign B = 'b0111111111111111;
        assign Opcode = OP_ADDCU;
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d004, 'd017, C, 'b1111111111111111, Flags, FLAG_NONE);

        // ---------------
        // SUB (5)
        // ---------------
        // what does it mean for it to overflow?

        // 0-0
        assign A = 'b0000000000000000;
        assign B = 'b0000000000000000;
        assign Opcode = OP_SUB;
        #1;
        tmp = Alu_unit_test('d005, 'd001, C, 'b0000000000000000, Flags, FLAG_NONE);

        // 2-1
        assign A = 'b0000000000000001;
        assign B = 'b0000000000000010;
        assign Opcode = OP_SUB;
        #1;
        tmp = Alu_unit_test('d005, 'd002, C, 'b0000000000000001, Flags, FLAG_NONE);

        // 5-5
        assign A = 'b0000000000000101;
        assign B = 'b0000000000000101;
        assign Opcode = OP_SUB;
        #1;
        tmp = Alu_unit_test('d005, 'd003, C, 'b0000000000000000, Flags, FLAG_NONE);

        // 5-6
        assign A = 'b0000000000000110;
        assign B = 'b0000000000000101;
        assign Opcode = OP_SUB;
        #1;
        tmp = Alu_unit_test('d005, 'd004, C, 'b1111111111111111, Flags, FLAG_CARRY);

        // 15 - -20
        assign A = 'b1111111111101100;
        assign B = 'b0000000000001111;
        assign Opcode = OP_SUB;
        #1;
        tmp = Alu_unit_test('d005, 'd005, C, 'b0000000000100011, Flags, FLAG_CARRY);

        // -3 - -2
        assign A = 'b1111111111111110;
        assign B = 'b1111111111111101;
        assign Opcode = OP_SUB;
        #1;
        tmp = Alu_unit_test('d005, 'd006, C, 'b1111111111111111, Flags, FLAG_CARRY);

        // -2 - -3
        assign A = 'b1111111111111101;
        assign B = 'b1111111111111110;
        assign Opcode = OP_SUB;
        #1;
        tmp = Alu_unit_test('d005, 'd007, C, 'b0000000000000001, Flags, FLAG_NONE);

        // 30000 - -30000
        assign A = 'b1000101011010000;
        assign B = 'b0111010100110000;
        assign Opcode = OP_SUB;
        #1;
        tmp = Alu_unit_test('d005, 'd008, C, 'b1110101001100000, Flags, FLAG_CARRY | FLAG_OVERFLOW);

        // -30000 - 30000
        assign A = 'b0111010100110000;
        assign B = 'b1000101011010000;
        assign Opcode = OP_SUB;
        #1;
        tmp = Alu_unit_test('d005, 'd009, C, 'b0001010110100000, Flags, FLAG_OVERFLOW);

        // ---------------
        // CMP (6)
        // ---------------

        // B - A
        assign A = 'b0000000000000000;
        assign B = 'b0000000000000000;
        assign Opcode = OP_CMP;
        #1;
        tmp = Alu_unit_test('d006, 'd001, C, 'b0000000000000000, Flags, FLAG_ZERO);

        assign A = 'b0000010010111001;
        assign B = 'b1010010001000111;
        assign Opcode = OP_CMP;
        #1;
        tmp = Alu_unit_test('d006, 'd002, C, 'b0000000000000000, Flags, FLAG_NONE);

        // A < B signed, unsigned
        assign A = 'b1000010010111001;
        assign B = 'b1010010001000111;
        assign Opcode = OP_CMP;
        #1;
        tmp = Alu_unit_test('d006, 'd003, C, 'b0000000000000000, Flags, FLAG_NEGATIVE);

        // A > B Signed, unsigned
        assign A = 'b1010010001000111;
        assign B = 'b1000010010111001;
        assign Opcode = OP_CMP;
        #1;
        tmp = Alu_unit_test('d006, 'd004, C, 'b0000000000000000, Flags, FLAG_LOW);

        // A < B Signed, A > B Unsigned
        assign A = 'b1010010001000111;
        assign B = 'b1111111010111001;
        assign Opcode = OP_CMP;
        #1;
        tmp = Alu_unit_test('d006, 'd005, C, 'b0000000000000000, Flags, FLAG_NEGATIVE);

        // A > B Signed, A < B Unsigned
        assign A = 'b1111111010111001;
        assign B = 'b1010010001000111;
        assign Opcode = OP_CMP;
        #1;
        tmp = Alu_unit_test('d006, 'd006, C, 'b0000000000000000, Flags, FLAG_LOW);

        // ---------------
        // AND (8)
        // ---------------

        assign A = 'b0000000000000000;
        assign B = 'b0000000000000000;
        assign Opcode = OP_AND;
        #1;
        tmp = Alu_unit_test('d008, 'd001, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign A = 'b0000000000000001;
        assign B = 'b0000000000000001;
        assign Opcode = OP_AND;
        #1;
        tmp = Alu_unit_test('d008, 'd002, C, 'b0000000000000001, Flags, FLAG_NONE);

        assign A = 'b0000000000000001;
        assign B = 'b0000000000000000;
        assign Opcode = OP_AND;
        #1;
        tmp = Alu_unit_test('d008, 'd003, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign A = 'b1111111111111111;
        assign B = 'b1111111111111111;
        assign Opcode = OP_AND;
        #1;
        tmp = Alu_unit_test('d008, 'd004, C, 'b1111111111111111, Flags, FLAG_NONE);

        assign A = 'b1010101010101010;
        assign B = 'b0101010101010101;
        assign Opcode = OP_AND;
        #1;
        tmp = Alu_unit_test('d008, 'd005, C, 'b0000000000000000, Flags, FLAG_NONE);

        // ---------------
        // OR (9)
        // ---------------

        assign A = 'b0000000000000000;
        assign B = 'b0000000000000000;
        assign Opcode = OP_OR;
        #1;
        tmp = Alu_unit_test('d009, 'd001, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign A = 'b0000000000000001;
        assign B = 'b0000000000000001;
        assign Opcode = OP_OR;
        #1;
        tmp = Alu_unit_test('d009, 'd002, C, 'b0000000000000001, Flags, FLAG_NONE);

        assign A = 'b0000000000000001;
        assign B = 'b0000000000000000;
        assign Opcode = OP_OR;
        #1;
        tmp = Alu_unit_test('d009, 'd003, C, 'b0000000000000001, Flags, FLAG_NONE);

        assign A = 'b1111111111111111;
        assign B = 'b1111111111111111;
        assign Opcode = OP_OR;
        #1;
        tmp = Alu_unit_test('d009, 'd004, C, 'b1111111111111111, Flags, FLAG_NONE);

        assign A = 'b1010101010101010;
        assign B = 'b0101010101010101;
        assign Opcode = OP_OR;
        #1;
        tmp = Alu_unit_test('d009, 'd005, C, 'b1111111111111111, Flags, FLAG_NONE);

        // ---------------
        // XOR (10)
        // ---------------

        assign A = 'b0000000000000000;
        assign B = 'b0000000000000000;
        assign Opcode = OP_XOR;
        #1;
        tmp = Alu_unit_test('d010, 'd001, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign A = 'b0000000000000001;
        assign B = 'b0000000000000001;
        assign Opcode = OP_XOR;
        #1;
        tmp = Alu_unit_test('d010, 'd002, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign A = 'b0000000000000001;
        assign B = 'b0000000000000000;
        assign Opcode = OP_XOR;
        #1;
        tmp = Alu_unit_test('d010, 'd003, C, 'b0000000000000001, Flags, FLAG_NONE);

        assign A = 'b1111111111111111;
        assign B = 'b1111111111111111;
        assign Opcode = OP_XOR;
        #1;
        tmp = Alu_unit_test('d010, 'd004, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign A = 'b1010101010101010;
        assign B = 'b0101010101010101;
        assign Opcode = OP_XOR;
        #1;
        tmp = Alu_unit_test('d010, 'd005, C, 'b1111111111111111, Flags, FLAG_NONE);

        // XOR  test 0001: `0 + 0 = 0` [-Z-__-_-] Zero Identity 1 ----------------------------------
        assign A = 'b0000000000000000;
        assign B = 'b0000000000000000;
        assign Opcode = OP_XOR;
        #1;
        tmp = Alu_unit_test('d010, 'd006, C, 'b0000000000000000, Flags, FLAG_NONE);

        // XOR  test 0002: `0 + 0 = 0` [-Z-__-_-] Zero Identity 2 ----------------------------------
        assign A = 'b1111111111111111;
        assign B = 'b1111111111111111;
        assign Opcode = OP_XOR;
        #1;
        tmp = Alu_unit_test('d010, 'd007, C, 'b0000000000000000, Flags, FLAG_NONE);

        // XOR  test 0003: Big xor Operation -------------------------------------------------------
        assign A = 'b1101110110011111;
        assign B = 'b1010111001101011;
        assign Opcode = OP_XOR;
        #1;
        tmp = Alu_unit_test('d010, 'd008, C, 'b0111001111110100, Flags, FLAG_NONE);

        // XOR  test 0004: Big xor Operation Back ------------------------------------------
        assign A = 'b0111100011110001;
        assign B = 'b1000011100001110;
        assign Opcode = OP_XOR;
        #1;
        tmp = Alu_unit_test('d010, 'd009, C, 'b1111111111111111, Flags, FLAG_NONE);

        // ---------------
        // NOT (11)
        // ---------------

        // No second side
        assign B = 0;

        assign A = 'b0000000000000000;
        assign Opcode = OP_NOT;
        #1;
        tmp = Alu_unit_test('d011, 'd001, C, 'b1111111111111111, Flags, FLAG_NONE);

        assign A = 'b0000000000000001;
        assign Opcode = OP_NOT;
        #1;
        tmp = Alu_unit_test('d011, 'd002, C, 'b1111111111111110, Flags, FLAG_NONE);

        assign A = 'b1111111100000000;
        assign Opcode = OP_NOT;
        #1;
        tmp = Alu_unit_test('d011, 'd003, C, 'b0000000011111111, Flags, FLAG_NONE);

        assign A = 'b1111111111111111;
        assign Opcode = OP_NOT;
        #1;
        tmp = Alu_unit_test('d011, 'd004, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign A = 'b1010101010101010;
        assign Opcode = OP_NOT;
        #1;
        tmp = Alu_unit_test('d011, 'd005, C, 'b0101010101010101, Flags, FLAG_NONE);

        // ---------------
        // LSH (12)
        // ---------------
        // Negative for right shift
        // A is shift amount

        assign A = 'b0000000000000001;
        assign B = 'b0000000000000001;
        assign Opcode = OP_LSH;
        #1;
        tmp = Alu_unit_test('d012, 'd001, C, 'b0000000000000010, Flags, FLAG_NONE);

        assign A = 'b0000000000000010;
        assign B = 'b0000000000000001;
        assign Opcode = OP_LSH;
        #1;
        tmp = Alu_unit_test('d012, 'd002, C, 'b0000000000000100, Flags, FLAG_NONE);

        assign A = 'b0000000000000100;
        assign B = 'b0000000001010000;
        assign Opcode = OP_LSH;
        #1;
        tmp = Alu_unit_test('d012, 'd003, C, 'b0000010100000000, Flags, FLAG_NONE);

        assign A = 'b0000000000000001;
        assign B = 'b1111111111111111;
        assign Opcode = OP_LSH;
        #1;
        tmp = Alu_unit_test('d012, 'd004, C, 'b1111111111111110, Flags, FLAG_NONE);

        // Right shifts should zero fill
        assign A = 'b1111111111111111;
        assign B = 'b0000100000000010;
        assign Opcode = OP_LSH;
        #1;
        tmp = Alu_unit_test('d012, 'd004, C, 'b0000010000000001, Flags, FLAG_NONE);

        assign A = 'b1111111111111001;
        assign B = 'b1111111110001000;
        assign Opcode = OP_LSH;
        #1;
        tmp = Alu_unit_test('d012, 'd005, C, 'b0000000111111111, Flags, FLAG_NONE);

        // Shift 16 always zero result
        assign A = 'b0000000000010000;
        assign B = 'b0100001101100110;
        assign Opcode = OP_LSH;
        #1;
        tmp = Alu_unit_test('d012, 'd006, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign A = 'b1111111111110000;
        assign B = 'b0011001001001111;
        assign Opcode = OP_LSH;
        #1;
        tmp = Alu_unit_test('d012, 'd007, C, 'b0000000000000000, Flags, FLAG_NONE);

        // ---------------
        // ASH (13)
        // ---------------
        // Negative for right shift
        // A is shift amount

        assign A = 'b0000000000000001;
        assign B = 'b0000000000000001;
        assign Opcode = OP_ASH;
        #1;
        tmp = Alu_unit_test('d013, 'd001, C, 'b0000000000000010, Flags, FLAG_NONE);

        assign A = 'b0000000000000010;
        assign B = 'b0000000000000001;
        assign Opcode = OP_ASH;
        #1;
        tmp = Alu_unit_test('d013, 'd002, C, 'b0000000000000100, Flags, FLAG_NONE);

        assign A = 'b0000000000000100;
        assign B = 'b0000000001010000;
        assign Opcode = OP_ASH;
        #1;
        tmp = Alu_unit_test('d013, 'd003, C, 'b0000010100000000, Flags, FLAG_NONE);

        assign A = 'b0000000000000001;
        assign B = 'b1111111111111111;
        assign Opcode = OP_ASH;
        #1;
        tmp = Alu_unit_test('d013, 'd004, C, 'b1111111111111110, Flags, FLAG_NONE);

        // Right shifts should sign extend
        assign A = 'b1111111111111111;
        assign B = 'b0000100000000010;
        assign Opcode = OP_ASH;  // -1
        #1;
        tmp = Alu_unit_test('d013, 'd005, C, 'b0000010000000001, Flags, FLAG_NONE);

        assign A = 'b1111111111111001;
        assign B = 'b1110110110001001;
        assign Opcode = OP_ASH;  // -7
        #1;
        tmp = Alu_unit_test('d013, 'd006, C, 'b1111111111011011, Flags, FLAG_NONE);

        assign A = 'b1111111111111100;
        assign B = 'b1000111101010010;
        assign Opcode = OP_ASH;  // -4
        #1;
        tmp = Alu_unit_test('d013, 'd007, C, 'b1111100011110101, Flags, FLAG_NONE);

        assign A = 'b1111111111111100;
        assign B = 'b0101111011011110;
        assign Opcode = OP_ASH;  // -4
        #1;
        tmp = Alu_unit_test('d013, 'd008, C, 'b0000010111101101, Flags, FLAG_NONE);

        assign A = 'b1111111111110100;
        assign B = 'b0110101111100101;
        assign Opcode = OP_ASH;  // -12
        #1;
        tmp = Alu_unit_test('d013, 'd009, C, 'b0000000000000110, Flags, FLAG_NONE);

        assign A = 'b1111111111110100;
        assign B = 'b1110001110100100;
        assign Opcode = OP_ASH;  // -12
        #1;
        tmp = Alu_unit_test('d013, 'd010, C, 'b1111111111111110, Flags, FLAG_NONE);

        // Shift 16
        assign A = 'b0000000000010000;
        assign B = 'b0100001101100110;
        assign Opcode = OP_ASH;
        #1;
        tmp = Alu_unit_test('d013, 'd011, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign A = 'b1111111111110000;
        assign B = 'b0011001001001111;
        assign Opcode = OP_ASH;
        #1;
        tmp = Alu_unit_test('d013, 'd012, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign A = 'b1111111111110000;
        assign B = 'b1100101100100100;
        assign Opcode = OP_ASH;
        #1;
        tmp = Alu_unit_test('d013, 'd013, C, 'b1111111111111111, Flags, FLAG_NONE);

        // ---------------
        // NOP (14)
        // ---------------

        // Test nothing is returned, regardless of input, and no flags
        assign A = 'b1111111111110000;
        assign B = 'b0011001001001111;
        assign Opcode = OP_NOP;
        #1;
        tmp = Alu_unit_test('d014, 'd007, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign A = 'b1110011100100110;
        assign B = 'b0000101001101000;
        assign Opcode = OP_NOP;
        #1;
        tmp = Alu_unit_test('d014, 'd007, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign A = 'b1010011010000111;
        assign B = 'b0111101101011111;
        assign Opcode = OP_NOP;
        #1;
        tmp = Alu_unit_test('d014, 'd007, C, 'b0000000000000000, Flags, FLAG_NONE);

        // ---------------
        // ADDI (15)
        // ---------------
        assign A = 'b0000000000000000;

        assign B = 'b0000000000000000;
        assign Opcode = ((OP_ADDI & 'hF00) | 'b00000000);
        #1;
        tmp = Alu_unit_test('d015, 'd001, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign B = 'b0000000000001010;
        assign Opcode = ((OP_ADDI & 'hF00) | 'b00001010);
        #1;
        tmp = Alu_unit_test('d015, 'd002, C, 'd20, Flags, FLAG_NONE);

        assign B = 'b0000000000010100;
        assign Opcode = ((OP_ADDI & 'hF00) | 'b00001010);
        #1;
        tmp = Alu_unit_test('d015, 'd003, C, 'd30, Flags, FLAG_NONE);

        assign B = 'b0000000000011110;
        assign Opcode = ((OP_ADDI & 'hF00) | 'b00010100);
        #1;
        tmp = Alu_unit_test('d015, 'd004, C, 'd50, Flags, FLAG_NONE);

        // Signed, so we don't return the carry flag.
        assign B = 'b0000000000011110;
        assign Opcode = ((OP_ADDI & 'hF00) | 'b11101100);
        #1;
        tmp = Alu_unit_test('d015, 'd005, C, 'd10, Flags, FLAG_NONE);

        // Signed overflow
        assign B = 'b0111111111111111;
        assign Opcode = ((OP_ADDI & 'hF00) | 'b01111111);
        #1;
        tmp = Alu_unit_test('d015, 'd006, C, 'b1000000001111110, Flags, FLAG_OVERFLOW);

        // -20 + - 30
        // Negative number
        assign B = 'b1111111111100010;
        assign Opcode = ((OP_ADDI & 'hF00) | 'b11101100);
        #1;
        tmp = Alu_unit_test('d015, 'd007, C, -'d50, Flags, FLAG_NONE);

        // ---------------
        // ADDUI (16)
        // ---------------

        assign B = 'b0000000000000000;
        assign Opcode = ((OP_ADDUI & 'hF00) | 'b00000000);
        #1;
        tmp = Alu_unit_test('d016, 'd001, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign B = 'b0000000000000001;
        assign Opcode = ((OP_ADDUI & 'hF00) | 'b00000000);
        #1;
        tmp = Alu_unit_test('d016, 'd002, C, 'b0000000000000001, Flags, FLAG_NONE);

        assign B = 'b0000000000000000;
        assign Opcode = ((OP_ADDUI & 'hF00) | 'b00000001);
        #1;
        tmp = Alu_unit_test('d016, 'd003, C, 'b0000000000000001, Flags, FLAG_NONE);

        // B = -189, IMM = 188
        assign B = 'b1111111101000011;
        assign Opcode = ((OP_ADDUI & 'hF00) | 'b10111100);
        #1;
        tmp = Alu_unit_test('d016, 'd004, C, 'b1111111111111111, Flags, FLAG_NONE);

        assign B = 'b1111111101101100;
        assign Opcode = ((OP_ADDUI & 'hF00) | 'b10010100);
        #1;
        tmp = Alu_unit_test('d016, 'd005, C, 'b0000000000000000, Flags, FLAG_CARRY);

        assign B = 'b1011110111000011;
        assign Opcode = ((OP_ADDUI & 'hF00) | 'b00010110);
        #1;
        tmp = Alu_unit_test('d016, 'd006, C, 'b1011110111011001, Flags, FLAG_NONE);

        // Unsigned, so we get carry.
        assign B = 'b0000000000011110;
        assign Opcode = ((OP_ADDUI & 'hF00) | 'b11101100);
        #1;
        tmp = Alu_unit_test('d016, 'd007, C, 'b0000000100001010, Flags, FLAG_NONE);

        // Signed overflow, we don't care cause unsigned
        assign B = 'b0111111111111111;
        assign Opcode = ((OP_ADDUI & 'hF00) | 'b01111111);
        #1;
        tmp = Alu_unit_test('d016, 'd008, C, 'b1000000001111110, Flags, FLAG_NONE);

        // ---------------
        // ADDCI (17)
        // ---------------

        assign B = 'b0000000000000000;
        assign Opcode = ((OP_ADDCI & 'hF00) | 'b00000000);
        assign Cin = 0;
        #1;
        tmp = Alu_unit_test('d017, 'd001, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign B = 'b0000000000000000;
        assign Opcode = ((OP_ADDCI & 'hF00) | 'b00000000);
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d017, 'd002, C, 'b0000000000000001, Flags, FLAG_NONE);

        assign B = 'b0111111111101110;
        assign Opcode = ((OP_ADDCI & 'hF00) | 'b01111010);
        assign Cin = 0;
        #1;
        tmp = Alu_unit_test('d017, 'd003, C, 'b1000000001101000, Flags, FLAG_OVERFLOW);

        // add signed
        assign B = 'd15;
        assign Opcode = ((OP_ADDCI & 'hF00) | 'b11011000);
        #1;
        tmp = Alu_unit_test('d017, 'd004, C, -'d25, Flags, FLAG_NONE);
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d017, 'd005, C, -'d24, Flags, FLAG_NONE);

        // 32767 + 0 -- right on edge of overflow
        assign B = 'b0111111111111111;
        assign Opcode = ((OP_ADDCI & 'hF00) | 'b00000000);
        assign Cin = 0;
        #1;
        tmp = Alu_unit_test('d017, 'd006, C, 'b0111111111111111, Flags, FLAG_NONE);
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d017, 'd007, C, 'b1000000000000000, Flags, FLAG_OVERFLOW);

        // 16384 + 16383 -- right on edge of overflow
        assign B = 'b0111111111111111;
        assign Opcode = ((OP_ADDCI & 'hF00) | 'b00000000);
        assign Cin = 0;
        #1;
        tmp = Alu_unit_test('d017, 'd008, C, 'b0111111111111111, Flags, FLAG_NONE);
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d017, 'd009, C, 'b1000000000000000, Flags, FLAG_OVERFLOW);

        // ---------------
        // ADDCUI (18)
        // ---------------

        assign A = 'b0000000000000000;

        assign B = 'b0000000000000000;
        assign Opcode = ((OP_ADDCUI & 'hF00) | 'b00000000);
        assign Cin = 0;
        #1;
        tmp = Alu_unit_test('d018, 'd001, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign B = 'b0000000000000000;
        assign Opcode = ((OP_ADDCUI & 'hF00) | 'b00000000);
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d018, 'd002, C, 'b0000000000000001, Flags, FLAG_NONE);

        assign B = 'b0000000000000000;
        assign Opcode = ((OP_ADDCUI & 'hF00) | 'b00000001);
        assign Cin = 0;
        #1;
        tmp = Alu_unit_test('d018, 'd003, C, 'b0000000000000001, Flags, FLAG_NONE);

        assign B = 'b0000000000000000;
        assign Opcode = ((OP_ADDCUI & 'hF00) | 'b00000001);
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d018, 'd004, C, 'b0000000000000010, Flags, FLAG_NONE);

        assign B = 'b1111111111111110;
        assign Opcode = ((OP_ADDCUI & 'hF00) | 'b00000001);
        assign Cin = 0;
        #1;
        tmp = Alu_unit_test('d018, 'd005, C, 'b1111111111111111, Flags, FLAG_NONE);

        assign B = 'b1111111111111110;
        assign Opcode = ((OP_ADDCUI & 'hF00) | 'b00000001);
        assign Cin = 1;
        #1;
        tmp = Alu_unit_test('d018, 'd006, C, 'b0000000000000000, Flags, FLAG_CARRY);

        // ---------------
        // SUBI (19)
        // ---------------
        assign A = 'b0000000000000000;
        assign Cin = 0;

        // 0-0
        assign B = 'b0000000000000001;
        assign Opcode = ((OP_SUBI & 'hF00) | 'b00000001);
        #1;
        tmp = Alu_unit_test('d019, 'd001, C, 'b0000000000000000, Flags, FLAG_NONE);

        // 2-1
        assign B = 'b0000000000000010;
        assign Opcode = ((OP_SUBI & 'hF00) | 'b00000001);
        #1;
        tmp = Alu_unit_test('d019, 'd002, C, 'b0000000000000001, Flags, FLAG_NONE);

        // 5-5
        assign B = 'b0000000000000101;
        assign Opcode = ((OP_SUBI & 'hF00) | 'b00000101);
        #1;
        tmp = Alu_unit_test('d019, 'd003, C, 'b0000000000000000, Flags, FLAG_NONE);

        // 5-6
        assign B = 'b0000000000000101;
        assign Opcode = ((OP_SUBI & 'hF00) | 'b00000110);
        #1;
        tmp = Alu_unit_test('d019, 'd004, C, 'b1111111111111111, Flags, FLAG_CARRY);

        // 15 - -20
        assign B = 'b0000000000001111;
        assign Opcode = ((OP_SUBI & 'hF00) | 'b11101100);
        #1;
        tmp = Alu_unit_test('d019, 'd005, C, 'b0000000000100011, Flags, FLAG_CARRY);

        // -3 - -2
        assign B = 'b1111111111111101;
        assign Opcode = ((OP_SUBI & 'hF00) | 'b11111110);
        #1;
        tmp = Alu_unit_test('d019, 'd006, C, 'b1111111111111111, Flags, FLAG_CARRY);

        // -2 - -3
        assign B = 'b1111111111111110;
        assign Opcode = ((OP_SUBI & 'hF00) | 'b11111101);
        #1;
        tmp = Alu_unit_test('d019, 'd007, C, 'b0000000000000001, Flags, FLAG_NONE);

        // -big - bigish
        assign B = 'b1000000000000000;
        assign Opcode = ((OP_SUBI & 'hF00) | 'b01111111);
        #1;
        tmp = Alu_unit_test('d019, 'd008, C, 'b0111111110000001, Flags, FLAG_OVERFLOW);

        // big - -bigish
        assign B = 'b0111111111111111;
        assign Opcode = ((OP_SUBI & 'hF00) | 'b10000000);
        #1;
        tmp = Alu_unit_test('d019, 'd009, C, 'b1000000001111111, Flags, FLAG_OVERFLOW | FLAG_CARRY);


        // ---------------
        // CMPI (20)
        // ---------------

        // B - A
        assign A = 'b0000000000000000;

        assign B = 'b0000000000000000;
        assign Opcode = ((OP_CMPI & 'hF00) | 'b00000000);
        #1;
        tmp = Alu_unit_test('d020, 'd001, C, 'b0000000000000000, Flags, FLAG_ZERO);

        assign B = 'b1010000100111000;
        assign Opcode = ((OP_CMPI & 'hF00) | 'b00010000);
        #1;
        tmp = Alu_unit_test('d020, 'd002, C, 'b0000000000000000, Flags, FLAG_NONE);

        // A < B signed, unsigned
        assign B = 'b0000000000000000;
        assign Opcode = ((OP_CMPI & 'hF00) | 'b11111111);
        #1;
        tmp = Alu_unit_test('d020, 'd003, C, 'b0000000000000000, Flags, FLAG_LOW | FLAG_NEGATIVE);

        // A > B Signed, unsigned
        assign B = 'b0000000000011001;
        assign Opcode = ((OP_CMPI & 'hF00) | 'b01111111);
        #1;
        tmp = Alu_unit_test('d020, 'd004, C, 'b0000000000000000, Flags, FLAG_LOW);

        // A < B Signed, A > B Unsigned
        assign B = 'b1111111111111111;
        assign Opcode = ((OP_CMPI & 'hF00) | 'b100000000);
        #1;
        tmp = Alu_unit_test('d020, 'd005, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign B = 'b0000000000000000;
        assign Opcode = ((OP_CMPI & 'hF00) | 'b00000001);
        #1;
        tmp = Alu_unit_test('d020, 'd006, C, 'b0000000000000000, Flags, FLAG_LOW);

        // ---------------
        // CMPUI (21)
        // ---------------

        // B - A
        assign A = 'b0000000000000000;

        assign B = 'b0000000000000000;
        assign Opcode = ((OP_CMPI & 'hF00) | 'b00000000);
        #1;
        tmp = Alu_unit_test('d021, 'd001, C, 'b0000000000000000, Flags, FLAG_ZERO);

        assign B = 'b1010000100111000;
        assign Opcode = ((OP_CMPI & 'hF00) | 'b00010000);
        #1;
        tmp = Alu_unit_test('d021, 'd002, C, 'b0000000000000000, Flags, FLAG_NONE);

        // A < B signed, unsigned
        assign B = 'b0000000000000000;
        assign Opcode = ((OP_CMPI & 'hF00) | 'b11111111);
        #1;
        tmp = Alu_unit_test('d021, 'd003, C, 'b0000000000000000, Flags, FLAG_NEGATIVE | FLAG_LOW);

        // A > B Signed, unsigned
        assign B = 'b1000010010111001;
        assign Opcode = ((OP_CMPI & 'hF00) | 'b01111111);
        #1;
        tmp = Alu_unit_test('d021, 'd004, C, 'b0000000000000000, Flags, FLAG_NONE);

        // ---------------
        // LSHI (22)
        // ---------------
        // Negative for right shift
        // A is shift amount

        assign A = 'b0000000000000000;

        assign B = 'b0000000000001001;
        assign Opcode = ((OP_LSHI & 'hF00) | 'b00000000);
        #1;
        tmp = Alu_unit_test('d022, 'd001, C, 'b0000000000001001, Flags, FLAG_NONE);

        assign B = 'b0000000000000001;
        assign Opcode = ((OP_LSHI & 'hF00) | 'b00000010);
        #1;
        tmp = Alu_unit_test('d022, 'd002, C, 'b0000000000000100, Flags, FLAG_NONE);

        assign B = 'b0000000001010000;
        assign Opcode = ((OP_LSHI & 'hF00) | 'b00000100);
        #1;
        tmp = Alu_unit_test('d022, 'd003, C, 'b0000010100000000, Flags, FLAG_NONE);

        assign B = 'b1111111111111111;
        assign Opcode = ((OP_LSHI & 'hF00) | 'b00000001);
        #1;
        tmp = Alu_unit_test('d022, 'd004, C, 'b1111111111111110, Flags, FLAG_NONE);

        // Right shifts should zero fill
        assign B = 'b0000100000000010;
        assign Opcode = ((OP_LSHI & 'hF00) | 'b11111111);
        #1;
        tmp = Alu_unit_test('d022, 'd005, C, 'b0000010000000001, Flags, FLAG_NONE);

        assign B = 'b1111111110001000;
        assign Opcode = ((OP_LSHI & 'hF00) | 'b11111001);
        #1;
        tmp = Alu_unit_test('d022, 'd006, C, 'b0000000111111111, Flags, FLAG_NONE);

        // Shift 16 always zero result
        assign B = 'b0100001101100110;
        assign Opcode = ((OP_LSHI & 'hF00) | 'b00010000);
        #1;
        tmp = Alu_unit_test('d022, 'd007, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign B = 'b0011001001001111;
        assign Opcode = ((OP_LSHI & 'hF00) | 'b11110000);
        #1;
        tmp = Alu_unit_test('d022, 'd008, C, 'b0000000000000000, Flags, FLAG_NONE);

        // ---------------
        // ASHI (23)
        // ---------------
        // Negative for right shift
        // A is shift amount

        assign B = 'b0000000000000001;
        assign Opcode = ((OP_ASHI & 'hF00) | 'b00000001);
        #1;
        tmp = Alu_unit_test('d023, 'd001, C, 'b0000000000000010, Flags, FLAG_NONE);

        assign B = 'b0000000000000001;
        assign Opcode = ((OP_ASHI & 'hF00) | 'b00000010);
        #1;
        tmp = Alu_unit_test('d023, 'd002, C, 'b0000000000000100, Flags, FLAG_NONE);

        assign B = 'b0000000001010000;
        assign Opcode = ((OP_ASHI & 'hF00) | 'b00000100);
        #1;
        tmp = Alu_unit_test('d023, 'd003, C, 'b0000010100000000, Flags, FLAG_NONE);

        assign B = 'b1111111111111111;
        assign Opcode = ((OP_ASHI & 'hF00) | 'b00000001);
        #1;
        tmp = Alu_unit_test('d023, 'd004, C, 'b1111111111111110, Flags, FLAG_NONE);

        // Right shifts should sign extend
        assign B = 'b0000100000000010;
        assign Opcode = ((OP_ASHI & 'hF00) | 'b11111111);
        #1;
        tmp = Alu_unit_test('d023, 'd005, C, 'b0000010000000001, Flags, FLAG_NONE);

        assign B = 'b1110110110001001;
        assign Opcode = ((OP_ASHI & 'hF00) | 'b11111001);
        #1;
        tmp = Alu_unit_test('d023, 'd006, C, 'b1111111111011011, Flags, FLAG_NONE);

        assign B = 'b1000111101010010;
        assign Opcode = ((OP_ASHI & 'hF00) | 'b11111100);
        #1;
        tmp = Alu_unit_test('d023, 'd007, C, 'b1111100011110101, Flags, FLAG_NONE);

        assign B = 'b0101111011011110;
        assign Opcode = ((OP_ASHI & 'hF00) | 'b11111100);
        #1;
        tmp = Alu_unit_test('d023, 'd008, C, 'b0000010111101101, Flags, FLAG_NONE);

        assign B = 'b0110101111100101;
        assign Opcode = ((OP_ASHI & 'hF00) | 'b11110100);
        #1;
        tmp = Alu_unit_test('d023, 'd009, C, 'b0000000000000110, Flags, FLAG_NONE);

        assign B = 'b1110001110100100;
        assign Opcode = ((OP_ASHI & 'hF00) | 'b11110100);
        #1;
        tmp = Alu_unit_test('d023, 'd010, C, 'b1111111111111110, Flags, FLAG_NONE);

        // Shift 16
        assign B = 'b0100001101100110;
        assign Opcode = ((OP_ASHI & 'hF00) | 'b00010000);
        #1;
        tmp = Alu_unit_test('d023, 'd011, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign B = 'b0011001001001111;
        assign Opcode = ((OP_ASHI & 'hF00) | 'b11110000);
        #1;
        tmp = Alu_unit_test('d023, 'd012, C, 'b0000000000000000, Flags, FLAG_NONE);

        assign B = 'b1100101100100100;
        assign Opcode = ((OP_ASHI & 'hF00) | 'b11110000);
        #1;
        tmp = Alu_unit_test('d023, 'd013, C, 'b1111111111111111, Flags, FLAG_NONE);

    end
endmodule

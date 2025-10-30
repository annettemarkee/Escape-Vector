module alu (
    A,
    B,
    C,
    Opcode,
    Flags,
    Cin
);

    localparam FLAG_CARRY_INDEX = 0;
    localparam FLAG_LOW_INDEX = 2;
    localparam FLAG_OVERFLOW_INDEX = 5;
    localparam FLAG_ZERO_INDEX = 6;
    localparam FLAG_NEGATIVE_INDEX = 7;

    localparam FLAG_NONE = 0;
    localparam FLAG_CARRY = (1 << FLAG_CARRY_INDEX);
    localparam FLAG_LOW = (1 << FLAG_LOW_INDEX);
    localparam FLAG_OVERFLOW = (1 << FLAG_OVERFLOW_INDEX);
    localparam FLAG_ZERO = (1 << FLAG_ZERO_INDEX);
    localparam FLAG_NEGATIVE = (1 << FLAG_NEGATIVE_INDEX);

    // Base Instructions
    localparam OP_ADD      = 12'b0000_0000_0000;
    localparam OP_ADDU     = 12'b0000_0001_0000;
    localparam OP_ADDC     = 12'b0000_0010_0000;
    localparam OP_ADDCU    = 12'b0000_0011_0000;
    localparam OP_SUB      = 12'b0000_0101_0000;
    localparam OP_CMP      = 12'b0000_0110_0000;
    localparam OP_CMPU     = 12'b0000_0111_0000;
    localparam OP_AND      = 12'b0000_1000_0000;
    localparam OP_OR       = 12'b0000_1001_0000;
    localparam OP_XOR      = 12'b0000_1010_0000;
    localparam OP_NOT      = 12'b0000_1011_0000;
    localparam OP_LSH      = 12'b0000_1100_0000;
    localparam OP_ASH      = 12'b0000_1101_0000;
    localparam OP_NOP      = 12'b0000_1110_0000; // No case, goes to default -> Zeroes out C and flags

    // Immediate Instructions
    localparam OP_ADDI     = 12'b0001_xxxx_xxxx;
    localparam OP_ADDUI    = 12'b0010_xxxx_xxxx;
    localparam OP_ADDCI    = 12'b0011_xxxx_xxxx;
    localparam OP_ADDCUI   = 12'b0100_xxxx_xxxx;
    localparam OP_SUBI     = 12'b0101_xxxx_xxxx;
    localparam OP_CMPI     = 12'b0110_xxxx_xxxx;
    localparam OP_CMPUI    = 12'b0111_xxxx_xxxx;
    localparam OP_LSHI     = 12'b1000_xxxx_xxxx;
    localparam OP_ASHI     = 12'b1001_xxxx_xxxx;

    input [15:0] A, B;
    input [0:0] Cin;
    input [11:0] Opcode;
    output reg [15:0] C;
    output reg [15:0] Flags;

    // temp variable for arithmetic
    reg [11:0] instruction;
    reg [ 7:0] immediate;
    reg [31:0] instrOut;


    /* 16-bit flags are as follows:
    Flags[FLAG_CARRY_INDEX]:    (C) Carry           1 if carry or borrow occurs in unsigned math
    Flags[FLAG_LOW_INDEX]:      (L) Low             1 if Rdest < Rsrc when both are considered UNsigned
    Flags[FLAG_OVERFLOW_INDEX]: (F) Flag/Overflow   1 if overflow occurs in signed math
    Flags[FLAG_ZERO_INDEX]:     (Z) Zero            1 if C is zero
    Flags[FLAG_NEGATIVE_INDEX]: (N) Negative        1 if Rdest > Rsrc when both are considered SIGNED
*/

    always @(A, B, Opcode, Cin) begin
        // set variables to 0 to prevent latches
        Flags = 0;
        C = 0;
        instruction = Opcode & 12'b1111_1111_0000;
        immediate = Opcode[7:0];
        instrOut = 0;

        casex (instruction)
            // Base Instructions
            // Add, [ADD src, dest]. Adds src to dest, calculating A + B.
            // A and B are treated as signed integers.
            OP_ADD: begin
                instrOut = addx(A);
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
            // Add Unsigned, [ADD src, dest]. Adds src to dest, calculating A + B.
            // A and B are treated as unsigned integers.
            OP_ADDU: begin
                instrOut = addux(A);
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
            // Add with Carry, [ADD src, dest]. Sums src, dest, and Carry, calculating A + B + Cin.
            // A and B are treated as signed integers.
            OP_ADDC: begin
                instrOut = addcx(A);
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
            // Add with Carry Unsigned, [ADD src, dest]. Sums src, dest, and Carry, calculating A + B + Cin.
            // A and B are treated as unsigned integers.
            OP_ADDCU: begin
                instrOut = addcux(A);
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
            // Subtract, [SUB src, dest]. Subtracts src from dest, calculating B - A.
            // A and B are treated as signed integers.
            OP_SUB: begin
                instrOut = subx(A);
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
            // Compare, [CMP src1, src2]. Calculates B - A, updating flags based on the result.
            // The output of B - A is not returned, and therefore C is always 0.
            // A and B are treated as signed integers.
            OP_CMP: begin
                instrOut = cmpx(A);
                C = 0;  // DON'T return output, JUST set flags
                Flags = instrOut[15:0];
            end
            // Compare Unsigned, [CMPU src1, src2]. Calculates B - A, updating flags based on the result.
            // The output of B - A is not returned, and therefore C is always 0.
            // A and B are treated as unsigned integers.
            OP_CMPU: begin
                // we decided to axe this one, right?
                Flags = 0;
                C = 0;
            end
            // Logical AND, [AND src, dest]. Bitwise AND on A and B.
            // Each bit of C is set to 1 if both of the corresponding A and B bits are also 1.
            OP_AND: begin
                C = A & B;
                Flags = 0;
            end
            // Logical OR, [OR src, dest]. Bitwise OR on A and B.
            // Each bit of C is set to 1 if either or both of the corresponding A or B bits are 1.
            OP_OR: begin
                C = A | B;
                Flags = 0;
            end
            // Logical Exclusive OR, [XOR src, dest]. Bitwise XOR on A and B.
            // Each bit of C is set to 1 if either of the corresponding A or B bits, but NOT both, are 1.
            OP_XOR: begin
                C = A ^ B;
                Flags = 0;
            end
            // Logical NOT, [NOT dest]. Bitwise NOT on A.
            // Inverts each bit of A, replacing 0s with 1s and 1s with 0s.
            OP_NOT: begin
                C = ~A;
                Flags = 0;
            end
            // Logical Shift, [LSH count, dest] Shifts B by an offset equal to A, padding with zeroes.
            // A is interpreted as signed. Shifts left (multiplying) if A is positive, and shifts right (dividing) if A is negative.
            OP_LSH: begin
                C = lshx(A);
                Flags = 0;
            end
            // Arithmetic Shift, [ASH count, dest] Shifts B by an offset equal to A, preserving B's sign.
            // A is interpreted as signed, B is interpreted as unsigned.
            // Shifts left (multiplying) if A is positive, and shifts right (dividing) if A is negative.
            // There is no arithmetic left shift, so in practice, if A is positive, a logical shift is performed.
            OP_ASH: begin
                C = ashx(A);
                Flags = 0;
            end
            // Immediate Instructions
            // Add with Immediate, [ADD imm, dest]. Adds imm to dest, calculating immediate + B.
            // imm and B are treated as signed integers.
            OP_ADDI: begin
                instrOut = addx($signed(immediate));
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
            // Add with Immediate Unsigned, [ADD imm, dest]. Adds imm to dest, calculating immediate + B.
            // imm and B are treated as unsigned integers.
            OP_ADDUI: begin
                instrOut = addux(immediate);
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
            // Add with Carry and Immediate, [ADD imm, dest]. Sums imm, dest, and Carry, calculating immediate + B + Cin.
            // imm and B are treated as signed integers.
            OP_ADDCI: begin
                instrOut = addcx($signed(immediate));
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
            // Add with Carry and Immediate Unsigned, [ADD imm, dest]. Sums imm, dest, and Carry, calculating immediate + B + Cin.
            // imm and B are treated as unsigned integers.
            OP_ADDCUI: begin
                instrOut = addcux(immediate);
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
            // Subtract Immediate, [SUB imm, dest]. Subtracts imm from dest, calculating B - immediate.
            // imm and B are treated as signed integers.
            OP_SUBI: begin
                instrOut = subx($signed(immediate));
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
            // Compare Immediate, [CMP imm, src2]. Calculates B - imm, updating flags based on the result.
            // The output of B - imm is not returned, and therefore C is always 0.
            // imm and B are treated as signed integers.
            OP_CMPI: begin
                instrOut = cmpx($signed(immediate));
                C = 0;  // DON'T return output, JUST set flags
                Flags = instrOut[15:0];
            end
            // Compare Immediate Unsigned, [CMP imm, src2]. Calculates B - imm, updating flags based on the result.
            // The output of B - imm is not returned, and therefore C is always 0.
            // imm and B are treated as unsigned integers.
            OP_CMPUI: begin
                C = 0;
                Flags = 0;
                // we axed this one, right?
            end
            // Logical Shift Immediate, [LSH imm, dest] Shifts B by an offset equal to imm, padding with zeroes.
            // imm is interpreted as signed. Shifts left (multiplying) if imm is positive, and shifts right (dividing) if imm is negative.
            OP_LSHI: begin
                C = lshx($signed(immediate));
                Flags = 0;
            end
            // Arithmetic Shift, [ASH imm, dest] Shifts B by an offset equal to imm, preserving B's sign.
            // imm is interpreted as signed. Shifts left (multiplying) if imm is positive, and shifts right (dividing) if imm is negative.
            // There is no arithmetic left shift, so in practice, if imm is positive, a logical shift is performed.
            OP_ASHI: begin
                // Signed for sign extension
                C = ashx($signed(immediate));
                Flags = 0;
            end
            // No Operation. Invoked for unused opcodes, as well as the NOP instruction. Nothing happens, outputs are wiped.
            default: begin
                C = 0;
                Flags = 0;
            end
        endcase
    end

    // ADD or ADDI
    // AImm = A or imm depending on calling instruction
    // 31:16 is C, 15:0 is Flags
    function [31:0] addx(input [15:0] AImm);
        reg signed [16:0] tempSigned;
        begin
            addx = 0;
            // Calculation
            tempSigned = $signed(AImm) + $signed(B);
            addx[31:16] = tempSigned[15:0];
            // Flags
            addx[15:0] = setFlagsAdd(AImm, tempSigned);
        end
    endfunction

    // ADDU or ADDUI
    // AImm = A or imm depending on calling instruction
    // 31:16 is C, 15:0 is Flags
    function [31:0] addux(input [15:0] AImm);
        reg [16:0] temp;
        begin
            addux = 0;
            // Calculation
            temp = $unsigned(B) + $unsigned(AImm);
            addux[31:16] = temp[15:0];
            // Flags
            addux[15:0] = setFlagsAddU(AImm, temp);
        end
    endfunction

    // ADDC or ADDCI
    // AImm = A or imm depending on calling instruction
    // 31:16 is C, 15:0 is Flags
    function [31:0] addcx(input [15:0] AImm);
        reg signed [16:0] tempSigned;
        begin
            addcx = 0;
            // Calculation
            tempSigned = $signed(AImm) + $signed(B) + Cin;
            addcx[31:16] = tempSigned[15:0];
            // Flags
            addcx[15:0] = setFlagsAdd(AImm, tempSigned);
        end
    endfunction

    // ADDCU or ADDCUI
    // AImm = A or imm depending on calling instruction
    // 31:16 is C, 15:0 is Flags
    function [31:0] addcux(input [15:0] AImm);
        reg [16:0] temp;
        begin
            addcux = 0;
            // Calculation
            temp = AImm + B + Cin;
            addcux[31:16] = temp[15:0];
            // Flags
            addcux[15:0] = setFlagsAddU(AImm, temp);
        end
    endfunction

    // SUB or SUBI
    // AImm = A or imm depending on calling instruction
    // 31:16 is C, 15:0 is Flags
    function [31:0] subx(input [15:0] AImm);
        reg signed [16:0] tempSigned;
        begin
            subx = 0;
            // Calculation
            tempSigned = $signed(B) - $signed(AImm);
            subx[31:16] = tempSigned[15:0];
            // Flags
            subx[15:0] = setFlagsSub(AImm, tempSigned);
        end
    endfunction

    // CMP or CMPI
    // AImm = A or imm depending on calling instruction
    // Flags are not updated by this operation, so cmpx returns 16 bits
    function [15:0] cmpx(input [15:0] AImm);
        reg signed [16:0] tempSigned;
        begin
            cmpx = 0;
            // Calculation
            tempSigned = $signed(B) - $signed(AImm);
            // Flags
            cmpx = setFlagsCmp(AImm, tempSigned);
        end
    endfunction

    // LSH or LSHI
    // AImm = A or imm depending on calling instruction
    // Flags are not updated by this operation, so lshx returns 16 bits
    function [15:0] lshx(input [15:0] AImm);
        begin
            lshx = 0;
            // Calculation
            // TODO: maybe simplify?
            if (AImm == 0) begin
                lshx = B;
            end else if (AImm[15] == 0) begin
                // Positive
                lshx = B << AImm;
            end else begin
                // Convert into positive right shift
                lshx = B >> $unsigned(-$signed(AImm));
            end
            // TODO: All bits shifted beyond B should be lost per cr16 page 91. Make sure overflow never happens, B << 16+ should be 0.
        end
    endfunction

    // ASH or ASHI
    // AImm = A or imm depending on calling instruction
    // Flags are not updated by this operation, so lshx returns 16 bits
    function [15:0] ashx(input [15:0] AImm);
        begin
            // TODO: maybe simplify?
            if (AImm == 0) begin
                ashx = B;
            end else if (AImm[15] == 0) begin
                // Positive
                ashx = B <<< AImm;
            end else begin
                // Convert into positive right shift. Sign here for extend
                ashx = $signed(B) >>> $unsigned(-$signed(AImm));
            end
            /* TODO: Ensure specification is matched with page 63 of cr16 as follows. <<< >>> operators MIGHT already do this.

            If the shift is to the left, high-order bits (including the sign bit) shifted
            out of dest are lost, and low-order bits emptied by the shift are filled
            with zeros. If the shift is to the right, low-order bits shifted out of dest
            are lost, and high-order bits emptied by the shift are filled from the
            original sign bit of dest.
        */
        end
    endfunction

    // Set flags for signed addition.
    // B can be directly read from ALU input.
    // AImm is an input because it may be A or Immediate.
    // CTemp is an input because C is not yet updated when this function is called.
    // Note CTemp is still 17 bits here.
    function [15:0] setFlagsAdd;
        input [15:0] AImm;
        input [16:0] CTemp;
        begin
            setFlagsAdd = 0;
            // Overflow flag is 1 if two numbers with the same sign are added, and the sign has changed
            setFlagsAdd[FLAG_OVERFLOW_INDEX] = (AImm[15] == B[15]) && (CTemp[15] != B[15]);
        end
    endfunction

    // Set flags for unsigned addition.
    // B can be directly read from ALU input.
    // AImm is an input because it may be A or Immediate.
    // CTemp is an input because C is not yet updated when this function is called.
    // Note CTemp is still 17 bits here.
    function [15:0] setFlagsAddU;
        input [15:0] AImm;
        input [16:0] CTemp;
        begin
            setFlagsAddU = 0;
            // Carry flag is 1 if carry or borrow occurs in unsigned math
            setFlagsAddU[FLAG_CARRY_INDEX] = (CTemp[16] == 1);
        end
    endfunction

    // Set flags for signed subtraction.
    // B can be directly read from ALU input.
    // AImm is an input because it may be A or Immediate.
    // CTemp is an input because C is not yet updated when this function is called.
    // Note CTemp is still 17 bits here.
    function [15:0] setFlagsSub;
        input [15:0] AImm;
        input [16:0] CTemp;
        begin
            setFlagsSub = 0;
            // Carry if borrow occurs: for subtraction, if B (unsigned) < A (unsigned)
            // TODO: can check this information using already known information
            setFlagsSub[FLAG_CARRY_INDEX]    = (B < AImm);
            // Overflow if two numbers with opposite signs are subtracted, and CTemp's sign has changed from B
            setFlagsSub[FLAG_OVERFLOW_INDEX] = ((AImm[15] != B[15]) && (CTemp[15] != B[15]));
        end
    endfunction

    // Set flags for compare.
    // B can be directly read from ALU input.
    // AImm is an input because it may be A or Immediate.
    // CTemp is an input because C is not yet updated when this function is called.
    function [15:0] setFlagsCmp;
        input [15:0] AImm;
        input [16:0] CTemp;
        begin
            setFlagsCmp                      = 0;
            // Zero if SRC1 = SRC2
            setFlagsCmp[FLAG_ZERO_INDEX]     = (AImm == B);
            // Negative if SRC1 > SRC2 (signed)
            setFlagsCmp[FLAG_NEGATIVE_INDEX] = ($signed(B) > $signed(AImm));
            // Low if SRC1 > SRC2 (unsigned)
            setFlagsCmp[FLAG_LOW_INDEX]      = $unsigned(AImm) > $unsigned(B);
        end
    endfunction

endmodule

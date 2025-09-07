module alu( A, B, C, Opcode, Flags, Cin
    );

`include "constants.vinc"

input [15:0] A, B;
input [0:0] Cin;
input [11:0] Opcode;
output reg [15:0] C;
output reg [15:0] Flags;

// temp variable for arithmitic
reg [15:0] imm_ext;
reg [7:0] instruction, immediate;
reg [31:0] instrOut;


/* 16-bit flags are as follows:
    Flags[FLAG_CARRY_INDEX]: (C) Carry               1 if carry or borrow occurs
    Flags[FLAG_LOW_INDEX]: (L) Low                   1 if Rdest < Rsrc when both are considered UNsigned
    Flags[FLAG_OVERFLOW_INDEX]: (F) Flag/Overflow    1 if arithmetic operation results in overflow
    Flags[FLAG_ZERO_INDEX]: (Z) Zero                 1 if C is zero
    Flags[FLAG_NEGATIVE_INDEX]: (N) Negative         1 if Rdest > Rsrc when both are considered SIGNED
*/

always @(A, B, Opcode, Cin)
begin
    // set variables to 0 to prevent latches
    Flags = 0;
    C = 0;
    imm_ext = 0;
    instruction = Opcode >> 4;
    immediate = Opcode & 8'b1111_1111;
    instrOut = 0;

    casex (instruction)
        // Base Instructions
        // Add, [ADD src, dest]. Adds src to dest, calculating A + B.
        // A and B are treated as signed integers.
        OP_ADD:
            begin
                instrOut = addx(A);
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
        // Add Unsigned, [ADD src, dest]. Adds src to dest, calculating A + B.
        // A and B are treated as unsigned integers.
        OP_ADDU:
            begin
                instrOut = addux(A);
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
        // Add with Carry, [ADD src, dest]. Sums src, dest, and Carry, calculating A + B + Cin.
        // A and B are treated as signed integers.
        OP_ADDC:
            begin
                instrOut = addcx(A);
                C = instrOut[31:16];
                Flags = instrOut[15:0];
        end
        // Add with Carry Unsigned, [ADD src, dest]. Sums src, dest, and Carry, calculating A + B + Cin.
        // A and B are treated as unsigned integers.
        OP_ADDCU:
            begin
                instrOut = addcux(A);
                C = instrOut[31:16];
                Flags = instrOut[15:0];
        end
        // Subtract, [SUB src, dest]. Subtracts src from dest, calculating B - A.
        // A and B are treated as signed integers.
        OP_SUB:
            begin        
                instrOut = subx(A);
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
        // Compare, [CMP src1, src2]. Calculates B - A, updating flags based on the result.
        // The output of B - A is not returned, and therefore C is always 0.
        // A and B are treated as signed integers.
        OP_CMP:
            begin
                instrOut = subx(A);
                C = 0; // DON'T return output, JUST set flags
                Flags = instrOut[15:0];
            end
        // Compare Unsigned, [CMPU src1, src2]. Calculates B - A, updating flags based on the result.
        // The output of B - A is not returned, and therefore C is always 0.
        // A and B are treated as unsigned integers.
        OP_CMPU:
            begin
                // we decided to axe this one, right?
                Flags = 0;
                C = 0;
            end
        // Logical AND, [AND src, dest]. Bitwise AND on A and B.
        // Each bit of C is set to 1 if both of the corresponding A and B bits are also 1.
        OP_AND:
            begin
                C = A & B;
                Flags = 0;
            end
        // Logical OR, [OR src, dest]. Bitwise OR on A and B.
        // Each bit of C is set to 1 if either or both of the corresponding A or B bits are 1.
        OP_OR:
            begin
                C = A | B;
                Flags = 0;
            end
        // Logical Exclusive OR, [XOR src, dest]. Bitwise XOR on A and B.
        // Each bit of C is set to 1 if either of the corresponding A or B bits, but NOT both, are 1.
        OP_XOR:
            begin
                C = A ^ B;
                Flags = 0;
            end
        // Logical NOT, [NOT dest]. Bitwise NOT on A.
        // Inverts each bit of A, replacing 0s with 1s and 1s with 0s.
        OP_NOT:
            begin
                C = ~A;
                Flags = 0;
            end
        // Logical Shift, [LSH count, dest] Shifts B by an offset equal to A, padding with zeroes.
        // A is interpreted as signed. Shifts left (multiplying) if A is positive, and shifts right (dividing) if A is negative.
        OP_LSH:
            begin
                if (A > 0)          C = B << A;
                else if (A < 0)     C = B >> A;
                else                C = B;

                Flags = 0;
                // TODO: All bits shifted beyond B should be lost per cr16 page 91. Make sure overflow never happens, B << 16+ should be 0.
            end
        // Arithmetic Shift, [ASH count, dest] Shifts B by an offset equal to A, preserving B's sign.
        // A is interpreted as signed, B is interpreted as unsigned.
        // Shifts left (multiplying) if A is positive, and shifts right (dividing) if A is negative.
        // There is no arithmetic left shift, so in practice, if A is positive, a logical shift is performed.
        OP_ASH:
            begin
                if (A > 0)          C = B <<< A;
                else if (A < 0)     C = B >>> A;
                else                C = B;

                Flags = 0;
                /* TODO: Ensure specification is matched with page 63 of cr16 as follows. <<< >>> operators MIGHT already do this.

                If the shift is to the left, high-order bits (including the sign bit) shifted
                out of dest are lost, and low-order bits emptied by the shift are filled
                with zeros. If the shift is to the right, low-order bits shifted out of dest
                are lost, and high-order bits emptied by the shift are filled from the
                original sign bit of dest.
                */
            end
        // Immediate Instructions
        // Add with Immediate, [ADD imm, dest]. Adds imm to dest, calculating immediate + B.
        // imm and B are treated as signed integers.
        OP_ADDI:
            begin
                instrOut = addx(immediate);
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
        // Add with Immediate Unsigned, [ADD imm, dest]. Adds imm to dest, calculating immediate + B.
        // imm and B are treated as unsigned integers.
        OP_ADDUI:
            begin
                instrOut = addux(immediate);
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
        // Add with Carry and Immediate, [ADD imm, dest]. Sums imm, dest, and Carry, calculating immediate + B + Cin.
        // imm and B are treated as signed integers.
        OP_ADDCI:
            begin                
                instrOut = addcx(immediate);
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
        // Add with Carry and Immediate Unsigned, [ADD imm, dest]. Sums imm, dest, and Carry, calculating immediate + B + Cin.
        // imm and B are treated as unsigned integers.
        OP_ADDCUI:
            begin
                instrOut = addcux(immediate);
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
        // Subtract Immediate, [SUB imm, dest]. Subtracts imm from dest, calculating B - immediate.
        // imm and B are treated as signed integers.
        OP_SUBI:
            begin
				instrOut = subx(immediate);
                C = instrOut[31:16];
                Flags = instrOut[15:0];
            end
        // Compare Immediate, [CMP imm, src2]. Calculates B - imm, updating flags based on the result.
        // The output of B - imm is not returned, and therefore C is always 0.
        // imm and B are treated as signed integers.
        OP_CMPI:
            begin
                instrOut = subx(immediate);
                C = 0; // DON'T return output, JUST set flags
                Flags = instrOut[15:0];
            end
        // Compare Immediate Unsigned, [CMP imm, src2]. Calculates B - imm, updating flags based on the result.
        // The output of B - imm is not returned, and therefore C is always 0.
        // imm and B are treated as unsigned integers.
        OP_CMPUI:
            begin
                C = 0;
                Flags = 0;
                // we axed this one, right?
            end
        // Logical Shift Immediate, [LSH imm, dest] Shifts B by an offset equal to imm, padding with zeroes.
        // imm is interpreted as signed. Shifts left (multiplying) if imm is positive, and shifts right (dividing) if imm is negative.
        OP_LSHI:
            begin
                if (immediate > 0)
                    C = B << immediate;
                else if (immediate < 0)
                    C = B >> immediate;
                else
                    C = B;
            Flags = 0;
            // TODO: All bits shifted beyond B should be lost per cr16 page 91. Make sure overflow never happens, B << 16+ should be 0.
        end
    // Arithmetic Shift, [ASH imm, dest] Shifts B by an offset equal to imm, preserving B's sign.
    // imm is interpreted as signed. Shifts left (multiplying) if imm is positive, and shifts right (dividing) if imm is negative.
    // There is no arithmetic left shift, so in practice, if imm is positive, a logical shift is performed.
    OP_ASHI:
        begin
            if (immediate > 0)
                C = B <<< immediate;
            else if (immediate < 0)
                C = B >>> immediate;
            else
                C = B;

            Flags = 0;
            /* TODO: Ensure specification is matched with page 63 of cr16 as follows. <<< >>> operators MIGHT already do this.

            If the shift is to the left, high-order bits (including the sign bit) shifted
            out of dest are lost, and low-order bits emptied by the shift are filled
            with zeros. If the shift is to the right, low-order bits shifted out of dest
            are lost, and high-order bits emptied by the shift are filled from the
            original sign bit of dest.
            */
        end

    // No Operation. Invoked for unused opcodes, as well as the NOP instruction. Nothing happens, outputs are wiped.
    default:
        begin
            C = 0;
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
        addx[FLAG_ZERO_INDEX]     = (tempSigned == 0);
        addx[FLAG_OVERFLOW_INDEX] = ((AImm[15] == B[15]) && (AImm[15] != tempSigned[15]));
        addx[FLAG_NEGATIVE_INDEX] = (tempSigned[15] == 1);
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
        temp = B + Aimm;
        addux[31:16] = temp[15:0];
        // Flags
        addux[FLAG_CARRY_INDEX] = temp[16] == 1;
        addux[FLAG_ZERO_INDEX] = (temp == 0);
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
        tempSigned = $signed(Aimm) + $signed(B) + Cin;
        addcx[31:16] = tempSigned[15:0];
        // Flags
		addcx[FLAG_ZERO_INDEX] = (tempSigned == 0);
        if ((~AImm[15] & ~B[15] & tempSigned[15]) | (AImm[15] & B[15] & ~tempSigned[15]))
            addcx[FLAG_OVERFLOW_INDEX] = 1'b1;
        addx[FLAG_NEGATIVE_INDEX] = (tempSigned[15] == 1);
    end
endfunction

// ADDCU or ADDCUI
function [31:0] addcux(input [15:0] AImm);
reg [16:0] temp;
    begin
        addcux = 0;
        // Calculation
        temp = AImm + B + Cin;
        addcux[31:16] = temp[15:0];
        // Flags
        addcx[FLAG_CARRY_INDEX] = temp[16];
		addcx[FLAG_ZERO_INDEX] = (temp == 0);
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
	    subx[FLAG_ZERO_INDEX] = (tempSigned == 0);
        if ((AImm[15] & ~B[15] & ~tempSigned[15]) | (~AImm[15] & B[15] & tempSigned[15]))
            subx[FLAG_OVERFLOW_INDEX] = 1'b1;
        addx[FLAG_NEGATIVE_INDEX] = (tempSigned[15] == 1);
    end
endfunction

endmodule
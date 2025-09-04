module alu( A, B, C, Opcode, Flags, Cin
    );

`include "constants.vinc"

input [15:0] A, B;
input [0:0] Cin;
input [11:0] Opcode;
output reg [15:0] C;
output reg [15:0] Flags;

// temp variable for arithmitic
reg signed [16:0] tempSigned;
reg [16:0] temp;
reg [15:0] imm_ext;
reg [7:0] instruction, immediate;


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
    temp = 0;
    imm_ext = 0;
    tempSigned = 0;
    instruction = Opcode >> 4;
    immediate = Opcode & 8'b1111_1111;

    casex (instruction)
        // Base Instructions
        // Add, [ADD src, dest]. Adds src to dest, calculating A + B.
        // A and B are treated as signed integers.
        OP_ADD:
            begin
                 C = addx(A);
                 Flags = addxFlags(A);
            end
        // Add Unsigned, [ADD src, dest]. Adds src to dest, calculating A + B.
        // A and B are treated as unsigned integers.
        OP_ADDU:
            begin
                temp = B + A;
                C = temp[15:0];

                Flags[FLAG_CARRY_INDEX] = temp[16] == 1;
                Flags[FLAG_ZERO_INDEX] = (C == 0);
                // No overflow in unsigned
                // Flags[FLAG_OVERFLOW_INDEX] = ((A[15] == B[15]) && (A[15] != C[15]));
            end
        // Add with Carry, [ADD src, dest]. Sums src, dest, and Carry, calculating A + B + Cin.
        // A and B are treated as signed integers.
        OP_ADDC:
            begin
                tempSigned = $signed(A) + $signed(B) + Cin;
                C = tempSigned[15:0];

                Flags = 0;
                
                Flags[FLAG_CARRY_INDEX] = tempSigned[16];
					 Flags[FLAG_ZERO_INDEX] = (C == 0);
                if ((~A[15] & ~B[15] & C[15]) | (A[15] & B[15] & ~C[15]))
                    Flags[FLAG_OVERFLOW_INDEX] = 1'b1;
                else
                    Flags[FLAG_OVERFLOW_INDEX] = 1'b0;

                Flags[FLAG_ZERO_INDEX] = (C == 0);
        end
        // Add with Carry Unsigned, [ADD src, dest]. Sums src, dest, and Carry, calculating A + B + Cin.
        // A and B are treated as unsigned integers.
        OP_ADDCU:
            begin
                temp = A + B + Cin;
                C = temp[15:0];

                Flags = 0;
                Flags[FLAG_CARRY_INDEX] = temp[16];
					 Flags[FLAG_ZERO_INDEX] = (C == 0);
					 
        end
        // Subtract, [SUB src, dest]. Subtracts src from dest, calculating B - A.
        // A and B are treated as signed integers.
        OP_SUB:
            begin        
                tempSigned = $signed(A) - $signed(B);
                C = tempSigned[15:0];

                Flags = 0;
                
                Flags[FLAG_CARRY_INDEX] = tempSigned[16];
					 Flags[FLAG_ZERO_INDEX] = (C == 0);
        
                if ((A[15] & ~B[15] & ~C[15]) | (~A[15] & B[15] & C[15]))
                        Flags[FLAG_OVERFLOW_INDEX] = 1'b1;
                else
                    Flags[FLAG_OVERFLOW_INDEX] = 1'b0;
            end
        // Compare, [CMP src1, src2]. Calculates B - A, updating flags based on the result.
        // The output of B - A is not returned, and therefore C is always 0.
        // A and B are treated as signed integers.
        OP_CMP:
            begin
                C = 0;
                Flags = 0;
                // Flags[2] = lowFlag(A, B);
                Flags[6] = zeroFlag(A, B);
                Flags[7] = negativeFlag(A, B);

                /* Starter code ahead, TODO: Examine this and see if more complex work is needed
                if( $signed(A) < $signed(B) ) Flags[1:0] = 2'b11;
                else Flags[1:0] = 2'b00;
                C = 0;
                Flags[4:2] = 3'b000;

                // both positive or both negative
                if( A[3] == B[3] )
                begin
                    if (A < B) Flags[1:0] = 2'b11;
                    else Flags[1:0] = 2'b00;
                end

                else if (A[3] == 1'b0) Flags[1:0] = 2'b00;
                else Flags[1:0] = 2'b01;
                Flags[4:2] = 3'b000;

                // C = ?? if I don;t specify, then I'm in trouble.
                C = 0;
                */
            end
        // Compare Unsigned, [CMPU src1, src2]. Calculates B - A, updating flags based on the result.
        // The output of B - A is not returned, and therefore C is always 0.
        // A and B are treated as unsigned integers.
        OP_CMPU:
            begin
                Flags = 0;
                // Flags[FLAG_LOW_INDEX] = lowFlag(A, B);
                Flags[FLAG_ZERO_INDEX] = zeroFlag(A, B);
                Flags[FLAG_NEGATIVE_INDEX] = negativeFlag(A, B);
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
                if (A > 0)            C = B << A;
                else if (A < 0)        C = B >> A;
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

                if (A > 0)
                    C = B <<< A;
                else if (A < 0)
                    C = B >>> A;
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

				
        //         Immediate Instructions
    
        // Add with Immediate, [ADD imm, dest]. Adds imm to dest, calculating immediate + B.
        // imm and B are treated as signed integers.
        OP_ADDI:
            begin
                C = addx(immediate);
                Flags = addxFlags(immediate);
                /*
 					 imm_ext = {12'b0, immediate}; // zero extend the immediate
				imm_ext = {12'b0, immediate}; // zero extend the immediate
                tempSigned = B + imm_ext;
    

                C = tempSigned[15:0];
                
                    
                Flags[FLAG_CARRY_INDEX] = tempSigned[16];
					 Flags[FLAG_ZERO_INDEX] = (C == 0);

                if ((~B[15] & ~imm_ext[15] & C[15]) | (B[15] & imm_ext[15] & ~C[15]))
                    Flags[FLAG_OVERFLOW_INDEX] = 1'b1;
                else
                    Flags[FLAG_OVERFLOW_INDEX] = 1'b0;
                    */
            end
				
            // Add with Immediate Unsigned, [ADD imm, dest]. Adds imm to dest, calculating immediate + B.
        // imm and B are treated as unsigned integers.
        OP_ADDUI:
            begin
                C = immediate + B; // TODO ensure this is correct way to calculate for unsigned
    
                Flags = 0;
                // TODO carry
                // Flags[0] =
                // TODO Overflow
                // Flags[5] =
            end
				
        // Add with Carry and Immediate, [ADD imm, dest]. Sums imm, dest, and Carry, calculating immediate + B + Cin.
        // imm and B are treated as signed integers.
        OP_ADDCI:
            begin                
                imm_ext = {{12{Opcode[3]}}, immediate};  // Sign-extend the 4-bit immediate
                    
                    
                tempSigned = B + imm_ext + Cin;  // Perform addition with carry-in
                
                // result
                C = tempSigned[15:0];
                
                Flags = 0;
                    
                Flags[FLAG_CARRY_INDEX] = tempSigned[16];
					 Flags[FLAG_ZERO_INDEX] = (C == 0);

                if ((~B[15] & ~imm_ext[15] & C[15]) | (B[15] & imm_ext[15] & ~C[15]))
                    Flags[FLAG_OVERFLOW_INDEX] = 1'b1;
                else
                    Flags[FLAG_OVERFLOW_INDEX] = 1'b0;
            end
        // Add with Carry and Immediate Unsigned, [ADD imm, dest]. Sums imm, dest, and Carry, calculating immediate + B + Cin.
        // imm and B are treated as unsigned integers.
        OP_ADDCUI:
            begin
                
            imm_ext = {12'b0, immediate}; // zero extend the immediate
                
            temp = B + imm_ext + Cin;
                
            C = temp[15:0];                  
                
            Flags = 0;
                
            Flags[FLAG_CARRY_INDEX] = temp[16];
				Flags[FLAG_ZERO_INDEX] = (C == 0);
                
            if ((~B[15] & ~imm_ext[15] & C[15]) | (B[15] &  imm_ext[15] & ~C[15]))   // Overflow
                    Flags[FLAG_OVERFLOW_INDEX] = 1'b1;
                else
                    Flags[FLAG_OVERFLOW_INDEX] = 1'b0;
        
        end
        // Subtract Immediate, [SUB imm, dest]. Subtracts imm from dest, calculating B - immediate.
        // imm and B are treated as signed integers.
        OP_SUBI:
            begin
					 imm_ext = {{12{Opcode[3]}}, immediate};  // Sign-extend the 4-bit immediate
					 
                tempSigned = $signed(B) - imm_ext;
                C = tempSigned[15:0];

                Flags = 0;
                
                Flags[FLAG_CARRY_INDEX] = tempSigned[16];
					 Flags[FLAG_ZERO_INDEX] = (C == 0);
        
                if ((A[15] & ~B[15] & ~C[15]) | (~A[15] & B[15] & C[15]))
                        Flags[FLAG_OVERFLOW_INDEX] = 1'b1;
                else
                    Flags[FLAG_OVERFLOW_INDEX] = 1'b0;
            end
        // Compare Immediate, [CMP imm, src2]. Calculates B - imm, updating flags based on the result.
        // The output of B - imm is not returned, and therefore C is always 0.
        // imm and B are treated as signed integers.
        OP_CMPI:
            begin
                C = 0;
                Flags = 0;
                // Flags[FLAG_LOW_INDEX] = lowFlag(immediate, B);
                Flags[FLAG_ZERO_INDEX] = zeroFlag(immediate, B);
                Flags[FLAG_NEGATIVE_INDEX] = negativeFlag(immediate, B);
            end
        // Compare Immediate Unsigned, [CMP imm, src2]. Calculates B - imm, updating flags based on the result.
        // The output of B - imm is not returned, and therefore C is always 0.
        // imm and B are treated as unsigned integers.
        OP_CMPUI:
            begin
                C = 0;
                Flags = 0;
                // Flags[FLAG_LOW_INDEX] = lowFlag(immediate, B);
                Flags[FLAG_ZERO_INDEX] = zeroFlag(immediate, B);
                Flags[FLAG_NEGATIVE_INDEX] = negativeFlag(immediate, B);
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
function [15:0] addx(input [15:0] AImm);
reg signed [16:0] tempSigned2;
    begin
        tempSigned2 = $signed(AImm) + $signed(B);
        addx = tempSigned2[15:0];
    end
endfunction

function [15:0] addxFlags(input [15:0] AImm);
    begin
        addxFlags = 0;
        // No carry in signed
        // Flags[FLAG_CARRY_INDEX] = tempSigned[16] == 1;
        addxFlags[FLAG_ZERO_INDEX]     = (C == 0);
        addxFlags[FLAG_OVERFLOW_INDEX] = ((AImm[15] == B[15]) && (AImm[15] != C[15]));
        addxFlags[FLAG_NEGATIVE_INDEX] = (C[15] == 1);
    end
endfunction


// task cmpx(AImm);
    // begin
        // // Calculate B - A
        // tempSigned = $signed(B) - $signed(AImm);
    // end
// endtask

function [0:0] zeroFlag (input [15:0] inA, inB);
    begin
        if (inA == inB) zeroFlag = 1;
        else zeroFlag = 0;
    end
endfunction

function [0:0] negativeFlag (input [15:0] inA, inB);
    begin
        if ($signed(inB) > $signed(inA)) negativeFlag = 1;
        else negativeFlag = 0;
    end
endfunction

endmodule


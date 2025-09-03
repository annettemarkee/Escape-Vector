module alu( A, B, C, Opcode, Flags, Cin
    );

input [15:0] A, B;
input [0:0] Cin;
input [7:0] Opcode;
output reg [15:0] C;
output reg [15:0] Flags;

/* 16-bit flags are as follows:
    Flags[0]: (C) Carry            1 if carry or borrow occurs
    Flags[2]: (L) Low              1 if Rdest < Rsrc when both are considered UNsigned
    Flags[5]: (F) Flag/Overflow    1 if arithmetic operation results in overflow
    Flags[6]: (Z) Zero             1 if C is zero
    Flags[7]: (N) Negative         1 if Rdest > Rsrc when both are considered SIGNED
	 //t
*/

// Base Instructions
parameter ADD      = 8'b0000_0000;
parameter ADDU     = 8'b0000_0001;
parameter ADDC     = 8'b0000_0010;
parameter ADDCU    = 8'b0000_0011;
parameter SUB      = 8'b0000_0101;
parameter CMP      = 8'b0000_0110;
parameter CMPU     = 8'b0000_0111;
parameter AND      = 8'b0000_1000;
parameter OR       = 8'b0000_1001;
parameter XOR      = 8'b0000_1010;
parameter NOT      = 8'b0000_1011;
parameter LSH      = 8'b0000_1100;
parameter ASH      = 8'b0000_1101;
parameter NOP      = 8'b0000_1110; // No case, goes to default -> Zeroes out C and flags

// Immediate Instructions
parameter ADDI     = 8'b0001_xxxx;
parameter ADDUI    = 8'b0010_xxxx;
parameter ADDCI    = 8'b0011_xxxx;
parameter ADDCUI   = 8'b0100_xxxx;
parameter SUBI     = 8'b0101_xxxx;
parameter CMPI     = 8'b0110_xxxx;
parameter CMPUI    = 8'b0111_xxxx;
parameter LSHI     = 8'b1000_xxxx;
parameter ASHI     = 8'b1001_xxxx;


always @(A, B, Opcode)
begin
    case (Opcode)

    //         Base Instructions

    // Add, [ADD src, dest]. Adds src to dest, calculating A + B.
    // A and B are treated as signed integers.
    ADD:
        begin
		  
		  /* Garrett CHANGE
		  
		  reg signed [16:0] temp;

    
		  temp = $signed(B) + $signed(A);

		  C = temp[15:0];
		  
		  Flags = 0;


		  Flags[5] = (~B[15] & ~A[15] & C[15]) | (B[15] & A[15] & ~C[15]);
		  
		  */
            C = A + B; // TODO change to signed calculation

            Flags = 0;
            // TODO carry
            // Flags[0] =
            // TODO Overflow
            // Flags[5] =

            /* Starter code for flags:
            if (C == 0) Flags[4] = 1'b1;
            else Flags[4] = 1'b0;
            if( (~A[3] & ~B[3] & C[3]) | (A[3] & B[3] & ~C[3]) ) Flags[2] = 1'b1;
            else Flags[2] = 1'b0;
            Flags[1:0] = 2'b00; Flags[3] = 1'b0;
            */
        end
    // Add Unsigned, [ADD src, dest]. Adds src to dest, calculating A + B.
    // A and B are treated as unsigned integers.
    ADDU:
        begin
		  
		  /* GARRETT CHANGE
		  
		  reg [16:0] temp;  // 16-bit result + carry

		  temp = B + A;

		  C = temp[15:0];

		  Flags[0] = temp[16];

		  Flags[5] = 0;
		  
		  */
            C = A + B; // TODO ensure this is correct way to calculate for unsigned

            Flags = 0;
            // TODO carry
            // Flags[0] =
            // TODO Overflow
            // Flags[5] =

            /* Starter code for flags:
            // perhaps if ({Flags[3], C} == 0) ....
            if (C == 0) Flags[4] = 1'b1;
            else Flags[4] = 1'b0;
            Flags[2:0] = 3'b000;
            */
        end
    // Add with Carry, [ADD src, dest]. Sums src, dest, and Carry, calculating A + B + Cin.
    // A and B are treated as signed integers.
    ADDC:
        begin
		  
		  /* GARRETT CHANGE
		  
				reg [16:0] temp;   // one extra bit for carry-out

				temp = $signed(A) + $signed(B) + Cin;
				C = temp[15:0];


            Flags = 0;
				
            Flags[0] = temp[16];

            if ((~A[15] & ~B[15] & C[15]) | (A[15] & B[15] & ~C[15]))
					Flags[5] = 1'b1;
				else
					Flags[5] = 1'b0;
					
		  */
            C = A + B + Cin; // TODO change to signed calculation

            Flags = 0;
            // TODO carry
            // Flags[0] =
            // TODO Overflow
            // Flags[5] =
        end
    // Add with Carry Unsigned, [ADD src, dest]. Sums src, dest, and Carry, calculating A + B + Cin.
    // A and B are treated as unsigned integers.
    ADDCU:
        begin
		  
		  /* GARRETT CHANGE
				reg [16:0] temp;  // // 16-bit ALU + carry (Easier to undersand and pull carry)
				
				temp = A + B + Flags[0];
				
				C = temp[15:0];


            Flags = 0;
				
            Flags[0] = temp[16];
				
				
            // TODO Overflow Garrett - do we need this if it is not signed
            // Flags[5] =

		  */
            C = A + B + Cin; // TODO ensure this is correct way to calculate for unsigned

            Flags = 0;
            // TODO carry
            // Flags[0] =
            // TODO Overflow
            // Flags[5] =
        end
    // Subtract, [SUB src, dest]. Subtracts src from dest, calculating B - A.
    // A and B are treated as signed integers.
    SUB:
        begin
		  
		  /* GARRETT CHANGE
				reg signed [16:0] temp; // 16-bit ALU + carry (Easier to undersand and pull carry)

				
				temp = $signed(A) - $signed(B);
				C = temp[15:0];

            Flags = 0;
				
            Flags[0] = temp[16];
       
            if ((A[15] & ~B[15] & ~C[15]) | (~A[15] & B[15] & C[15]))
					Flags[5] = 1'b1;
				else
					Flags[5] = 1'b0;
		  
		  */
            C = A - B; // TODO change to signed calculation

            Flags = 0;
            // TODO carry
            // Flags[0] =
            // TODO Overflow
            // Flags[5] =

            /* Starter code for flags:
            if (C == 0) Flags[4] = 1'b1;
            else Flags[4] = 1'b0;
            if( (~A[3] & ~B[3] & C[3]) | (A[3] & B[3] & ~C[3]) ) Flags[2] = 1'b1;
            else Flags[2] = 1'b0;
            Flags[1:0] = 2'b00; Flags[3] = 1'b0;
            */
        end
    // Compare, [CMP src1, src2]. Calculates B - A, updating flags based on the result.
    // The output of B - A is not returned, and therefore C is always 0.
    // A and B are treated as signed integers.
    CMP:
        begin
            C = 0;
            Flags = 0;
            Flags[2] = lowFlag(A, B);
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
    CMPU:
        begin
            Flags = 0;
            Flags[2] = lowFlag(A, B);
            Flags[6] = zeroFlag(A, B);
            Flags[7] = negativeFlag(A, B);
        end
    // Logical AND, [AND src, dest]. Bitwise AND on A and B.
    // Each bit of C is set to 1 if both of the corresponding A and B bits are also 1.
    AND:
        begin
            C = A & B;
            Flags = 0;
        end
    // Logical OR, [OR src, dest]. Bitwise OR on A and B.
    // Each bit of C is set to 1 if either or both of the corresponding A or B bits are 1.
    OR:
        begin
            C = A | B;
            Flags = 0;
        end
    // Logical Exclusive OR, [XOR src, dest]. Bitwise XOR on A and B.
    // Each bit of C is set to 1 if either of the corresponding A or B bits, but NOT both, are 1.
    XOR:
        begin
            C = A ^ B;
            Flags = 0;
        end
    // Logical NOT, [NOT dest]. Bitwise NOT on A.
    // Inverts each bit of A, replacing 0s with 1s and 1s with 0s.
    NOT:
        begin
            C = ~A;
            Flags = 0;
        end
    // Logical Shift, [LSH count, dest] Shifts B by an offset equal to A, padding with zeroes.
    // A is interpreted as signed. Shifts left (multiplying) if A is positive, and shifts right (dividing) if A is negative.
    LSH:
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
    ASH:
        begin
		  
            if (A > 0)            C = B <<< A;
            else if (A < 0)        C = B >>> A;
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

    //         Immediate Instructions

    // Add with Immediate, [ADD imm, dest]. Adds imm to dest, calculating Opcode[3:0] + B.
    // imm and B are treated as signed integers.
    ADDI:
        begin
            C = Opcode[3:0] + B; // TODO change to signed calculation

            Flags = 0;
            // TODO carry
            // Flags[0] =
            // TODO Overflow
            // Flags[5] =
        end
    // Add with Immediate Unsigned, [ADD imm, dest]. Adds imm to dest, calculating Opcode[3:0] + B.
    // imm and B are treated as unsigned integers.
    ADDUI:
        begin
            C = Opcode[3:0] + B; // TODO ensure this is correct way to calculate for unsigned

            Flags = 0;
            // TODO carry
            // Flags[0] =
            // TODO Overflow
            // Flags[5] =
        end
    // Add with Carry and Immediate, [ADD imm, dest]. Sums imm, dest, and Carry, calculating Opcode[3:0] + B + Cin.
    // imm and B are treated as signed integers.
    ADDCI:
        begin
		  
		  /* This is what came to my mind - Garrett
		   
				reg [16:0] temp;              // 16-bit ALU + carry (Easier to undersand and pull carry)
				reg [15:0] imm_ext;           // zero-extended immediate
				
				
				imm_ext = {{12{Opcode[3]}}, Opcode[3:0]};  // Sign-extend the 4-bit immediate
				
				
				temp = B + imm_ext + Cin;  // Perform addition with carry-in
				
				// result
				C = temp[15:0];
				
            Flags = 0;
				
				
            Flags[0] = temp[16];

             if ((~B[15] & ~imm_ext[15] & C[15]) | (B[15] & imm_ext[15] & ~C[15]))
					Flags[5] = 1'b1;
				 else
					Flags[5] = 1'b0;

		  
		  */
            C = Opcode[3:0] + B + Cin; // TODO change to signed calculation
            Flags = 0;
            // TODO carry
            // Flags[0] =
            // TODO Overflow
            // Flags[5] =
        end
    // Add with Carry and Immediate Unsigned, [ADD imm, dest]. Sums imm, dest, and Carry, calculating Opcode[3:0] + B + Cin.
    // imm and B are treated as unsigned integers.
    ADDCUI:
        begin
		  /* This is what came to my mind - Garrett
		  
				reg [16:0] temp;              // 16-bit ALU + carry 16-bit ALU + carry (Easier to undersand and pull carry)
				reg [15:0] imm_ext;           // zero-extended immediate
				
				imm_ext = {12'b0, Opcode[3:0]}; // zero extend the immediate
				
            temp = B + imm_ext + Flags[0];  // Perform addition with carry-in
				
            C = temp[15:0];                  

				
            Flags = 0;
				
            Flags[0] = temp[16];             // carry-out
				
            if ((~B[15] & ~imm_ext[15] & C[15]) | (B[15] &  imm_ext[15] & ~C[15]))   // Overflow
					Flags[5] = 1'b1;
				else 
					Flags[5] = 1'b0;
		  */
		  
            // TODO ensure this is correct way to calculate for unsigned
            C = Opcode[3:0] + B + Cin;
            Flags = 0;
            // TODO carry
            // Flags[0] =
            // TODO Overflow
            // Flags[5] =
        end
    // Subtract Immediate, [SUB imm, dest]. Subtracts imm from dest, calculating B - Opcode[3:0].
    // imm and B are treated as signed integers.
    SUBI:
        begin
            C = B - Opcode[3:0];  // TODO change to signed calculation
            Flags = 0;
        end
    // Compare Immediate, [CMP imm, src2]. Calculates B - imm, updating flags based on the result.
    // The output of B - imm is not returned, and therefore C is always 0.
    // imm and B are treated as signed integers.
    CMPI:
        begin
            C = 0;
            Flags = 0;
            Flags[2] = lowFlag(Opcode[3:0], B);
            Flags[6] = zeroFlag(Opcode[3:0], B);
            Flags[7] = negativeFlag(Opcode[3:0], B);
        end
    // Compare Immediate Unsigned, [CMP imm, src2]. Calculates B - imm, updating flags based on the result.
    // The output of B - imm is not returned, and therefore C is always 0.
    // imm and B are treated as unsigned integers.
    CMPUI:
        begin
            C = 0;
            Flags = 0;
            Flags[2] = lowFlag(Opcode[3:0], B);
            Flags[6] = zeroFlag(Opcode[3:0], B);
            Flags[7] = negativeFlag(Opcode[3:0], B);
        end
    // Logical Shift Immediate, [LSH imm, dest] Shifts B by an offset equal to imm, padding with zeroes.
    // imm is interpreted as signed. Shifts left (multiplying) if imm is positive, and shifts right (dividing) if imm is negative.
    LSHI:
        begin
            if (Opcode[3:0] > 0)        C = B << Opcode[3:0];
            else if (Opcode[3:0] < 0)    C = B >> Opcode[3:0];
            else                        C = B;

            Flags = 0;
            // TODO: All bits shifted beyond B should be lost per cr16 page 91. Make sure overflow never happens, B << 16+ should be 0.
        end
    // Arithmetic Shift, [ASH imm, dest] Shifts B by an offset equal to imm, preserving B's sign.
    // imm is interpreted as signed. Shifts left (multiplying) if imm is positive, and shifts right (dividing) if imm is negative.
    // There is no arithmetic left shift, so in practice, if imm is positive, a logical shift is performed.
    ASHI:
        begin
            if (Opcode[3:0] > 0)        C = B <<< Opcode[3:0];
            else if (Opcode[3:0] < 0)    C = B >>> Opcode[3:0];
            else                        C = B;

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
            Flags = 0;
        end
    endcase
end

function [1:0] lowFlag (input [15:0] inA, inB);
    begin
        if (inB < inA) lowFlag = 1;
        else lowFlag = 0;
    end
endfunction

function [1:0] zeroFlag (input [15:0] inA, inB);
    begin
        if (inA == inB) zeroFlag = 1;
        else zeroFlag = 0;
    end
endfunction

function [1:0] negativeFlag (input [15:0] inA, inB);
    begin
        if ($signed(inB) > $signed(inA)) negativeFlag = 1;
        else negativeFlag = 0;
    end
endfunction

endmodule

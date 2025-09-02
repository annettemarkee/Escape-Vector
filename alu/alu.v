module alu( A, B, C, Opcode, Flags, Cin
    );
input [15:0] A, B;
input [7:0] Opcode;
output reg [15:0] C;
output reg [15:0] Flags;

/* 16-bit flags are as follows:
	Flags[0]: (C) Carry				1 if carry or borrow occurs
	Flags[2]: (L) Low				1 if Rdest < Rsrc when both are considered UNsigned
	Flags[5]: (F) Flag/Overflow		1 if arithmetic operation results in overflow
	Flags[6]: (Z) Zero				1 if C is zero
	Flags[7]: (N) Negative			1 if Rdest > Rsrc when both are considered SIGNED
*/

// Base Instructions
parameter ADD		= 8'b0000_0000;
parameter ADDU		= 8'b0000_0001;
parameter ADDC		= 8'b0000_0010;
parameter ADDCU		= 8'b0000_0011;
parameter SUB 		= 8'b0000_0101;
parameter CMP 		= 8'b0000_0110;
parameter CMPU	 	= 8'b0000_0111;
parameter AND		= 8'b0000_1000;
parameter OR		= 8'b0000_1001;
parameter XOR		= 8'b0000_1010;
parameter NOT		= 8'b0000_1011;
parameter LSH		= 8'b0000_1100;
parameter ASH		= 8'b0000_1101;
parameter NOP		= 8'b0000_1110; // No case, goes to default -> Zeroes out C and flags

// Immediate Instructions
parameter ADDI		= 8'b0001_xxxx;
parameter ADDUI		= 8'b0010_xxxx;
parameter ADDCI		= 8'b0011_xxxx;
parameter ADDCUI	= 8'b0100_xxxx;
parameter SUBI		= 8'b0101_xxxx;
parameter CMPI		= 8'b0110_xxxx;
parameter CMPUI		= 8'b0111_xxxx;
parameter LSHI		= 8'b1000_xxxx;
parameter ASHI		= 8'b1001_xxxx;


always @(A, B, Opcode)
begin
	case (Opcode)

	// 		Base Instructions

	// Add, [ADD src, dest]. Adds src to dest, calculating A + B.
	// A and B are treated as signed integers.
	ADD:
		begin
			C = A + B;
			if (C == '0) Flags[4] = 1'b1;
			else Flags[4] = 1'b0;
			if( (~A[3] & ~B[3] & C[3]) | (A[3] & B[3] & ~C[3]) ) Flags[2] = 1'b1;
			else Flags[2] = 1'b0;
			Flags[1:0] = 2'b00; Flags[3] = 1'b0;
		end
	// Add Unsigned, [ADD src, dest]. Adds src to dest, calculating A + B.
	// A and B are treated as unsigned integers.
	ADDU:
		begin
			{Flags[3], C} = A + B;
			// perhaps if ({Flags[3], C} == '0) ....
			if (C == '0) Flags[4] = 1'b1; 
			else Flags[4] = 1'b0;
			Flags[2:0] = 3'b000;
		end
	// Add with Carry, [ADD src, dest]. Sums src, dest, and Carry, calculating A + B + Flags[0].
	// A and B are treated as signed integers.
	ADDC:
		begin
			// TODO implement
			C = '0;
			Flags = '0;
		end
	// Add with Carry Unsigned, [ADD src, dest]. Sums src, dest, and Carry, calculating A + B + Flags[0].
	// A and B are treated as unsigned integers.
	ADDCU:
		begin
			// TODO implement
			C = '0;
			Flags = '0;
		end
	// Subtract, [SUB src, dest]. Subtracts src from dest, calculating B - A.
	// A and B are treated as signed integers.
	SUB: 
		begin
			C = A - B;
			if (C == '0) Flags[4] = 1'b1;
			else Flags[4] = 1'b0;
			if( (~A[3] & ~B[3] & C[3]) | (A[3] & B[3] & ~C[3]) ) Flags[2] = 1'b1;
			else Flags[2] = 1'b0;
			Flags[1:0] = 2'b00; Flags[3] = 1'b0;
		end
	// Compare, [CMP src1, src2]. Calculates B - A, updating flags based on the result.
	// The output of B - A is not returned, and therefore C is always 0.
	// A and B are treated as signed integers.
	CMP:
		begin
			if( $signed(A) < $signed(B) ) Flags[1:0] = 2'b11;
			else Flags[1:0] = 2'b00;
			C = '0;
			Flags[4:2] = 3'b000;

			// both positive or both negative
			/*if( A[3] == B[3] )
			begin
				if (A < B) Flags[1:0] = 2'b11;
				else Flags[1:0] = 2'b00;
			end

			else if (A[3] == 1'b0) Flags[1:0] = 2'b00;
			else Flags[1:0] = 2'b01;
			Flags[4:2] = 3'b000;

			// C = ?? if I don;t specify, then I'm in trouble.
			C = '0;
			*/
		end
	// Compare Unsigned, [CMPU src1, src2]. Calculates B - A, updating flags based on the result.
	// The output of B - A is not returned, and therefore C is always 0.
	// A and B are treated as unsigned integers.
	CMPU:
		begin
			// TODO implement
			C = '0;
			Flags = '0;
		end
	// Logical AND, [AND src, dest]. Bitwise AND on A and B.
	// Each bit of C is set to 1 if both of the corresponding A and B bits are also 1.
	AND:
		begin
			C = A & B;
			Flags = '0;
			Flags[0] = 1'b0;				// Carry impossible
			if (C < ) Flags[2] = 1'b0; // Low
			Flags[5] = 1'b0; 				// Flag/Overflow impossible
			if (C = '0) Flags[6] = 1'b1;	// Zero
			Flags[7] = 1'b0; // Negative
		end
	// Logical OR, [OR src, dest]. Bitwise OR on A and B.
	// Each bit of C is set to 1 if either or both of the corresponding A or B bits are 1.
	OR:
		begin
			C = A | B;
			// TODO: Flags
			Flags = '0;
		end
	// Logical Exclusive OR, [XOR src, dest]. Bitwise XOR on A and B.
	// Each bit of C is set to 1 if either of the corresponding A or B bits, but NOT both, are 1.
	XOR:
		begin
			C = A ^ B;
			// TODO: Flags
			Flags = '0;
		end
	// Logical NOT, [NOT dest]. Bitwise NOT on A.
	// Inverts each bit of A, replacing 0s with 1s and 1s with 0s.
	NOT:
		begin
			C = ~A;
			// TODO: Flags 
			Flags = '0;
		end
	// Logical Shift, [LSH count, dest] Shifts B by an offset equal to A, padding with zeroes.
	// A is interpreted as signed. Shifts left (multiplying) if A is positive, and shifts right (dividing) if A is negative.
	LSH:
		begin
			if (A > 0)			C = B << A;
			else if (A < 0)		C = B >> A;
			else				C = B;
			// TODO: Flags
			Flags = '0;
		end
	// Arithmetic Shift, [ASH count, dest] Shifts B by an offset equal to A, preserving B's sign.
	// A is interpreted as signed. Shifts left (multiplying) if A is positive, and shifts right (dividing) if A is negative.
	// There is no arithmetic left shift, so in practice, if A is positive, a logical shift is performed.
	ASH:
		begin
			if (A > 0)			C = B <<< A;
			else if (A < 0)		C = B >>> A;
			else				C = B;
			// TODO: Flags
			Flags = '0;
		end

	// 		Immediate Instructions

	// Add with Immediate, [ADD imm, dest]. Adds imm to dest, calculating Opcode[3:0] + B.
	// imm and B are treated as signed integers.
	ADDI:
		begin
			// TODO implement
			C = '0;
			Flags = '0;
		end
	// Add with Immediate Unsigned, [ADD imm, dest]. Adds imm to dest, calculating Opcode[3:0] + B.
	// imm and B are treated as unsigned integers.
	ADDUI:
		begin
			// TODO implement
			C = '0;
			Flags = '0;
		end
	// Add with Carry and Immediate, [ADD imm, dest]. Sums imm, dest, and Carry, calculating Opcode[3:0] + B + Flags[0].
	// imm and B are treated as signed integers.
	ADDCI:
		begin
			// TODO implement
			C = '0;
			Flags = '0;
		end
	// Add with Carry and Immediate Unsigned, [ADD imm, dest]. Sums imm, dest, and Carry, calculating Opcode[3:0] + B + Flags[0].
	// imm and B are treated as unsigned integers.
	ADDCUI:
		begin
			// TODO implement
			C = '0;
			Flags = '0;
		end
	// Subtract Immediate, [SUB imm, dest]. Subtracts imm from dest, calculating B - Opcode[3:0].
	// imm and B are treated as signed integers.
	SUBI:
		begin
			// TODO implement
			C = '0;
			Flags = '0;
		end
	// Compare Immediate, [CMP imm, src2]. Calculates B - imm, updating flags based on the result.
	// The output of B - imm is not returned, and therefore C is always 0.
	// imm and B are treated as signed integers.
	CMPI:
		begin
			// TODO implement
			C = '0;
			Flags = '0;
		end
	// Compare Immediate Unsigned, [CMP imm, src2]. Calculates B - imm, updating flags based on the result.
	// The output of B - imm is not returned, and therefore C is always 0.
	// imm and B are treated as unsigned integers.
	CMPUI:
		begin
			// TODO implement
			C = '0;
			Flags = '0;
		end
	// Logical Shift Immediate, [LSH imm, dest] Shifts B by an offset equal to imm, padding with zeroes.
	// imm is interpreted as signed. Shifts left (multiplying) if imm is positive, and shifts right (dividing) if imm is negative.
	LSHI:
		begin
			// TODO implement
			C = '0;
			Flags = '0;
		end
	// Arithmetic Shift, [ASH imm, dest] Shifts B by an offset equal to imm, preserving B's sign.
	// imm is interpreted as signed. Shifts left (multiplying) if imm is positive, and shifts right (dividing) if imm is negative.
	// There is no arithmetic left shift, so in practice, if imm is positive, a logical shift is performed.
	ASHI:
		begin
			// TODO implement
			C = '0;
			Flags = '0;
		end

	// No Operation. Invoked for unused opcodes, as well as the NOP instruction. Nothing happens, outputs are wiped.
	default: 
		begin
			C = '0;
			Flags = '0;
		end
	endcase
end

endmodule

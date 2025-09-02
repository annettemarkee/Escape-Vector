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
	ADD:
		begin
			C = A + B;
			if (C == '0) Flags[4] = 1'b1;
			else Flags[4] = 1'b0;
			if( (~A[3] & ~B[3] & C[3]) | (A[3] & B[3] & ~C[3]) ) Flags[2] = 1'b1;
			else Flags[2] = 1'b0;
			Flags[1:0] = 2'b00; Flags[3] = 1'b0;
		end
	ADDU:
		begin
			{Flags[3], C} = A + B;
			// perhaps if ({Flags[3], C} == '0) ....
			if (C == '0) Flags[4] = 1'b1; 
			else Flags[4] = 1'b0;
			Flags[2:0] = 3'b000;
		end
	SUB:
		begin
			C = A - B;
			if (C == '0) Flags[4] = 1'b1;
			else Flags[4] = 1'b0;
			if( (~A[3] & ~B[3] & C[3]) | (A[3] & B[3] & ~C[3]) ) Flags[2] = 1'b1;
			else Flags[2] = 1'b0;
			Flags[1:0] = 2'b00; Flags[3] = 1'b0;
		end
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
	OR:
		begin
			C = A | B;
			// TODO: Flags
			Flags = '0;
		end
	XOR:
		begin
			C = A ^ B;
			// TODO: Flags
			Flags = '0;
		end
	NOT:
		begin
			C = ~A;
			// TODO: Flags 
			Flags = '0;
		end
	LSH:
		begin
			C = A << 1; // Logical shift, fills with zeroes
			// TODO: Flags
			Flags = '0;
		end
	RSH:
		begin
			C = A >> 1; // Logical shift, fills with zeroes
			// TODO: Flags
			Flags = '0;
		end
	ALSH:
		begin
			C = A << B; // Count shift, shifts A by B amount
			// TODO: Flags
			Flags = '0;
		end
	ARSH:
		begin
			C = A >> B; // Count shift, shifts A by B amount
			// TODO: Flags
			Flags = '0;
		end
	default: 
		begin
			C = '0;
			Flags = '0;
		end
	endcase
end

endmodule

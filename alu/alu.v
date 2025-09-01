module alu( A, B, C, Opcode, Flags, Cin
    );
input [15:0] A, B;
input [7:0] Opcode;
output reg [15:0] C;
output reg [15:0] Flags;

parameter ADD		= 8'b00000000;
parameter ADDU		= 8'b00000001;
parameter ADDI		= 8'b00000010;
parameter ADDUI		= 8'b00000011;
parameter ADDC		= 8'b00000100;
parameter ADDCU		= 8'b00000101;
parameter ADDCI		= 8'b00000110;
parameter ADDCUI	= 8'b00000111;
parameter SUB 		= 8'b00010000;
parameter SUBI		= 8'b00010001;
parameter CMP 		= 8'b00100000;
parameter CMPU	 	= 8'b00100001;
parameter CMPI		= 8'b00100011;
parameter CMPUI		= 8'b00100011;
parameter AND		= 8'b00110000;
parameter OR		= 8'b00110001;
parameter XOR		= 8'b00110010;
parameter NOT		= 8'b00110011;
parameter LSH		= 8'b01000000;
parameter LSHI		= 8'b01000001;
parameter RSH		= 8'b01010000;
parameter RSHI		= 8'b01010000;
parameter ALSH		= 8'b01100000;
parameter ARSH		= 8'b01110000;
parameter NOP		= 8'b11110000;

always @(A, B, Opcode)
begin
	case (Opcode)
	ADDU:
		begin
		{Flags[3], C} = A + B;
		// perhaps if ({Flags[3], C} == 5'b00000) ....
		if (C == 4'b0000) Flags[4] = 1'b1; 
		else Flags[4] = 1'b0;
		Flags[2:0] = 3'b000;
		end
	ADD:
		begin
		C = A + B;
		if (C == 4'b0000) Flags[4] = 1'b1;
		else Flags[4] = 1'b0;
		if( (~A[3] & ~B[3] & C[3]) | (A[3] & B[3] & ~C[3]) ) Flags[2] = 1'b1;
		else Flags[2] = 1'b0;
		Flags[1:0] = 2'b00; Flags[3] = 1'b0;

		end
	SUB:
		begin
		C = A - B;
		if (C == 4'b0000) Flags[4] = 1'b1;
		else Flags[4] = 1'b0;
		if( (~A[3] & ~B[3] & C[3]) | (A[3] & B[3] & ~C[3]) ) Flags[2] = 1'b1;
		else Flags[2] = 1'b0;
		Flags[1:0] = 2'b00; Flags[3] = 1'b0;
		end
	CMP:
		begin
		if( $signed(A) < $signed(B) ) Flags[1:0] = 2'b11;
		else Flags[1:0] = 2'b00;
		C = 4'b0000;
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
		C = 4'b0000;
		*/
		end
	default: 
		begin
			C = 4'b0000;
			Flags = 5'b00000;
		end
	endcase
end

endmodule

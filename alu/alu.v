module alu(A, B, Opcode, C, Flags);
	input [15:0] A, B;
	input [7:0] Opcode;
	output wire [15:0] C;
	output wire [15:0] Flags; // Pending discussion about how setting flags is done
endmodule

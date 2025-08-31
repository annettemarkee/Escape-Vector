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

	// Code for the testbench
	initial begin

		// Naieve implementation of the first bench, will talk to will
		// tomorrow

		// So the alu get's passed the 8 bits which are for it, not the muxes
		//
		// For the purposes of this test, Rsrc,Rdest arent extant, so we
		// ignore those
		//
		// How do we run the testbench? I think that's what questa is?
		//
		// TODO: Write a fake alu which will just return a set flags and
		// opcode, to test these tests (make sure I'm not writing verilog
		// wrong somehow)


		// Alu test 0001 -------------------------------------------------------
		A =      'b0000000000000000; // 0
		B =      'b0000000000000000; // 0
		Opcode = 'b00000101; // Add

		// I think we need a delay... TODO: Do we?
		#1;

		// Check the returned value
		if (C != 'b0000000000000000) begin
			$display("Alu test 0001 failing, C != 0");
		end

		// Check the part of the flags register we care about ([11:0])
		// TODO: Make sure I'm doing this syntax right to isolate the bits
		Flags_Target = 'b000000000000;
		if (Flags[11:0] == Flags_Target) begin
			$display("Alu test 0001 failed, Got Flags: %b, expected: %b",
				Flags, Flags_Target);
		end


	end
endmodule

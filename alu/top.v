module top (
    input  [9:0] SW,      // switches on DE1-SoC
    input  [3:0]  PUSHB,     
    output [10:0] LED,    // red LEDs
    output [6:0] HEX0, HEX1, HEX2, HEX3
);

wire [15:0] ouput;
wire [15:0] a_in;
wire [15:0] b_in = 16'b0000000000000100;  // constant 4
wire [0,0] carry;
wire [11:0] operation;
wire [15,0] out;
wire [15:0] flags_out;

	 // Connect switches to opcode
    assign operation = {2'b00, SW[9:0]}; 
	 
	 
	 reg [3:0] a_latched;

	 always @(posedge PUSHB[0] or posedge PUSHB[1] or posedge PUSHB[2] or posedge PUSHB[3]) begin
		a_latched <= PUSHB;  // latches which buttons are pressed
	 end

	 assign a_in[3:0] = a_latched;  // connect to ALU input
	 assign a_in[15:4] = 12'b0;     // other bits zero
	 
	 
	 assign LED = flags_out[10:0];  // first 11 flags shown on LEDs

ALU alu  (
	.A(a_in),
	.B(b-in),
	.Cin(carry),
	.Opcode(operation);
	.C(out),
	.Flags(flags_out)
);

	 bcd_to_sev_seg d0(.bcd(out[3:0]),   .seven_seg(HEX0)); // least significant 
    bcd_to_sev_seg d1(.bcd(out[7:4]),   .seven_seg(HEX1));
    bcd_to_sev_seg d2(.bcd(out[11:8]),  .seven_seg(HEX2));
    bcd_to_sev_seg d3(.bcd(out[15:12]), .seven_seg(HEX3)); // most significant
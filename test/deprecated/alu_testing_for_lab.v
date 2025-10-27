module top (
    input  [9:0] SW,       // switches on DE1-SoC
    input  [3:0] PUSH_A,
    output [9:0] LED_out,  // red LEDs
    output [6:0] HEX0,
    HEX1,
    HEX2,
    HEX3
);

    wire [15:0] a_in;
    wire [15:0] b_in = 16'b0000000000000100;  // constant 4
    wire [ 0:0] carry = 0;
    wire [11:0] operation;
    wire [15:0] out;
    wire [ 9:0] flags_out;


    // Connect switches to opcode
    assign operation  = {SW[9:0], 2'b00};




    assign a_in[3:0]  = ~PUSH_A;  // connect to ALU input
    assign a_in[15:4] = 12'b0;  // other bits zero



    assign LED_out[0] = flags_out[0];  // Carry
    assign LED_out[2] = flags_out[2];  // low
    assign LED_out[5] = flags_out[5];  // over
    assign LED_out[6] = flags_out[6];  // zero
    assign LED_out[7] = flags_out[7];  // negative


    alu alu_test (
        .A(a_in),
        .B(b_in),
        .Cin(carry),
        .Opcode(operation),
        .C(out),
        .Flags(flags_out)
    );




    bch_to_sev_seg d0 (
        .bch(out[3:0]),
        .seven_seg(HEX0)
    );  // least significant 
    bch_to_sev_seg d1 (
        .bch(out[7:4]),
        .seven_seg(HEX1)
    );
    bch_to_sev_seg d2 (
        .bch(out[11:8]),
        .seven_seg(HEX2)
    );
    bch_to_sev_seg d3 (
        .bch(out[15:12]),
        .seven_seg(HEX3)
    );  // most significant

endmodule

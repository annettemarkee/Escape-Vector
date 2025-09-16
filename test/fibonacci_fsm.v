// fsm controller for lab02 testing, will directly control alu_datapath to calculate fibonacci
// numbers. Counts up to 610, which requires 14 additions


module fibonacci_fsm (
    input wire clock,
    input wire reset,
    output reg flags_write_enable,
    output reg [15:0] regEnable,
    output reg [11:0] opcode,
    output reg [3:0] muxAsel,
    output reg [3:0] muxBsel,
    output reg regloadEnable,
    output reg regload,
    output reg [15:0] display
);

    `include "../constants.vinc";

    reg [3:0] state;


    // reset state, asynchronous to clock
    always @(posedge reset) begin
        if (reset) begin
            state = 0;
        end
    end

    /* state  action
    *  0      write 0 into reg 0
    *  1      write 1 into reg 1
    *  3      write (r0 + r1) into r0
    *  4      write (r0 + r1) into r1 -- goto state 3
    */

    // Internal logic
    always @(posedge clock) begin
        case (state)
            4'b0000: state <= 4'b0001;
            4'b0001: state <= 4'b0010;
            4'b0010: state <= 4'b0011;
            4'b0011: state <= 4'b0100;
            4'b0100: state <= 4'b0101;
            4'b0101: state <= 4'b0110;
            4'b0110: state <= 4'b0111;
            4'b0111: state <= 4'b1000;
            4'b1000: state <= 4'b1001;
            4'b1001: state <= 4'b1010;
            4'b1010: state <= 4'b1011;
            4'b1011: state <= 4'b1100;
            4'b1100: state <= 4'b1101;
            4'b1101: state <= 4'b1110;
            4'b1110: state <= 4'b1111;
            4'b1111: state <= 4'b1111; // just stay in 0xF forever
        endcase
    end

    // Output logic
    // ALWAYS UPDATE ALL THE OUTPUTS SO THERE ARE NO LATCHES
    always @(state) begin
        case (state)
            4'b0000: begin // write a 0 into reg0                              // 0
                flags_write_enable = 0;
                regEnable = 'b0000000000000001;
                opcode = 'b000000000000;
                muxAsel = 'b0000;
                muxBsel = 'b0000;
                regloadEnable = 1;
                regload = 'b0000000000000000;
                display = 'h0000;

            end
            4'b0001: begin // write a 1 into reg1                              // 1
                flags_write_enable = 0;
                regEnable = 'b0000000000000010;
                opcode = 'b000000000000;
                muxAsel = 'b0000;
                muxBsel = 'b0000;
                regloadEnable = 1;
                regload = 'b0000000000000001;
                display = 'h0000;

            end
            4'b0010: begin // do an addition of r0 and r1, load into r0        // 1
                flags_write_enable = 1;
                regEnable = 'b0000000000000001; // r0
                opcode = OP_ADD;
                muxAsel 'b0000; // reg 0
                muxBsel = 'b0001; // reg 1
                regloadEnable = 0;
                regload = 'b0000000000000000;
                display = 'h0000;

            end
            4'b0011: begin // add r0 and r1, load into r1                      // 2
                flags_write_enable = 1;
                regEnable = 'b0000000000000010; // r1
                opcode = OP_ADD;
                muxAsel 'b0000; // reg 0
                muxBsel = 'b0001; // reg 1
                regloadEnable = 0;
                regload = 'b0000000000000000;
                display = 'h0000;

            end
            4'b0100: begin                                                     // 3
                flags_write_enable = 1;
                regEnable = 'b0000000000000001; // r0
                opcode = OP_ADD;
                muxAsel 'b0000; // reg 0
                muxBsel = 'b0001; // reg 1
                regloadEnable = 0;
                regload = 'b0000000000000000;
                display = 'h0000;

            end
            4'b0101: begin                                                     // 5
                flags_write_enable = 1;
                regEnable = 'b0000000000000010; // r1
                opcode = OP_ADD;
                muxAsel 'b0000; // reg 0
                muxBsel = 'b0001; // reg 1
                regloadEnable = 0;
                regload = 'b0000000000000000;
                display = 'h0000;

            end
            4'b0110: begin                                                     // 8
                flags_write_enable = 1;
                regEnable = 'b0000000000000001; // r0
                opcode = OP_ADD;
                muxAsel 'b0000; // reg 0
                muxBsel = 'b0001; // reg 1
                regloadEnable = 0;
                regload = 'b0000000000000000;
                display = 'h0000;

            end
            4'b0111: begin                                                     // 13
                flags_write_enable = 1;
                regEnable = 'b0000000000000010; // r1
                opcode = OP_ADD;
                muxAsel 'b0000; // reg 0
                muxBsel = 'b0001; // reg 1
                regloadEnable = 0;
                regload = 'b0000000000000000;
                display = 'h0000;

            end
            4'b1000: begin                                                     // 21
                flags_write_enable = 1;
                regEnable = 'b0000000000000001; // r0
                opcode = OP_ADD;
                muxAsel 'b0000; // reg 0
                muxBsel = 'b0001; // reg 1
                regloadEnable = 0;
                regload = 'b0000000000000000;
                display = 'h0000;

            end
            4'b1001: begin                                                     // 34
                flags_write_enable = 1;
                regEnable = 'b0000000000000010; // r1
                opcode = OP_ADD;
                muxAsel 'b0000; // reg 0
                muxBsel = 'b0001; // reg 1
                regloadEnable = 0;
                regload = 'b0000000000000000;
                display = 'h0000;

            end
            4'b1010: begin                                                     // 55
                flags_write_enable = 1;
                regEnable = 'b0000000000000001; // r0
                opcode = OP_ADD;
                muxAsel 'b0000; // reg 0
                muxBsel = 'b0001; // reg 1
                regloadEnable = 0;
                regload = 'b0000000000000000;
                display = 'h0000;

            end
            4'b1011: begin                                                     // 89
                flags_write_enable = 1;
                regEnable = 'b0000000000000010; // r1
                opcode = OP_ADD;
                muxAsel 'b0000; // reg 0
                muxBsel = 'b0001; // reg 1
                regloadEnable = 0;
                regload = 'b0000000000000000;
                display = 'h0000;

            end
            4'b1100: begin                                                     // 144
                flags_write_enable = 1;
                regEnable = 'b0000000000000001; // r0
                opcode = OP_ADD;
                muxAsel 'b0000; // reg 0
                muxBsel = 'b0001; // reg 1
                regloadEnable = 0;
                regload = 'b0000000000000000;
                display = 'h0000;

            end
            4'b1101: begin                                                     // 233
                flags_write_enable = 1;
                regEnable = 'b0000000000000010; // r1
                opcode = OP_ADD;
                muxAsel 'b0000; // reg 0
                muxBsel = 'b0001; // reg 1
                regloadEnable = 0;
                regload = 'b0000000000000000;
                display = 'h0000;

            end
            4'b1110: begin                                                     // 377
                flags_write_enable = 1;
                regEnable = 'b0000000000000001; // r0
                opcode = OP_ADD;
                muxAsel 'b0000; // reg 0
                muxBsel = 'b0001; // reg 1
                regloadEnable = 0;
                regload = 'b0000000000000000;
                display = 'h0000;

            end
            4'b1111: begin                                                     // 610
                flags_write_enable = 0;
                regEnable = 'b0000000000000000; // r0
                opcode = 'b000000000000;
                muxAsel 'b0000;
                muxBsel = 'b0000;
                regloadEnable = 0;
                regload = 'b0000000000000000;
                //TODO: make this get information from the datapath, there's no way to read
                display = 'h0000;

                // Just chill here forever
            end
        endcase
    end

endmodule

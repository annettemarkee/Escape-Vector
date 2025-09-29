/*
Instantiated by memory_test.v to test memory for Lab 3.
Performs the following on memory:
Write-Read-Modify-Write-Read-Verify
*/
module memory_fsm (
    /*
    input wire clock,
    input wire reset,
    output reg flags_write_enable,
    output reg [15:0] regEnable,
    output reg [11:0] opcode,
    output reg [3:0] muxAsel,
    output reg [3:0] muxBsel,
    output reg regloadEnable,
    output reg [15:0] regload,
    output reg [3:0] readout_reg_selector
    */
    input wire clock,
    input wire reset,
    input wire d_out_a, d_out_b,
    output reg [15:0] data_a, data_b,
    output reg [15:0] addr_a, addr_b
);

    `include "../constants.vinc"

    reg [3:0] state;


    /* state  action
    *  0      write 0 into reg 0
    *  1      write 1 into reg 1
    *  3      write (r0 + r1) into r0
    *  4      write (r0 + r1) into r1 -- goto state 3
    */

    // Internal logic
    always @(posedge clock or posedge reset) begin
        if (reset) begin
            state = 0;
        end else begin
            case (state)
                4'b0000: state <= 4'b0001;
                4'b0001: state <= 4'b0010;
                4'b0010: state <= 4'b0011;
                4'b0011: state <= 4'b0010;
                default: state <= 4'b0000;
            endcase
        end
    end

    // Output logic
    // ALWAYS UPDATE ALL THE OUTPUTS SO THERE ARE NO LATCHES
    always @(state) begin
        case (state)
            4'b0000: begin  // write a 0 into reg0                              // 0
                flags_write_enable = 0;
                regEnable = 'b0000000000000001;
                opcode = 'b000000000000;
                muxAsel = 'b0000;
                muxBsel = 'b0000;
                regloadEnable = 1;
                regload = 'b0000000000000001;
                readout_reg_selector = 'b0001;

            end
            4'b0001: begin  // write a 1 into reg1                              // 1
                flags_write_enable = 0;
                regEnable = 'b0000000000000010;
                opcode = 'b000000000000;
                muxAsel = 'b0000;
                muxBsel = 'b0000;
                regloadEnable = 1;
                regload = 'b0000000000000001;
                readout_reg_selector = 'b0000;

            end
            4'b0010: begin  // do an addition of r0 and r1, load into r0        // 1
                flags_write_enable = 1;
                regEnable = 'b0000000000000001;  // r0
                opcode = OP_ADD;
                muxAsel = 'b0000;  // reg 0
                muxBsel = 'b0001;  // reg 1
                regloadEnable = 0;
                regload = 'b0000000000000000;
                readout_reg_selector = 'b0001;

            end
            4'b0011: begin  // add r0 and r1, load into r1                      // 2
                flags_write_enable = 1;
                regEnable = 'b0000000000000010;  // r1
                opcode = OP_ADD;
                muxAsel = 'b0000;  // reg 0
                muxBsel = 'b0001;  // reg 1
                regloadEnable = 0;
                regload = 'b0000000000000000;
                readout_reg_selector = 'b0000;

            end
            default: begin
                flags_write_enable = 0;
                regEnable = 'b0000000000000000;
                opcode = 'b000000000000;
                muxAsel = 'b0000;
                muxBsel = 'b0000;
                regloadEnable = 0;
                regload = 'b0000000000000000;
                readout_reg_selector = 'b0000;
            end
        endcase
    end
endmodule

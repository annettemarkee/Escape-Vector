// for lab02 testing of alu_datapath, was instantiated within ./fsm_housing.v,
// to be connected into alu_datapath

// Will preform many arithmetic logic tests, running through (nearly) every op
module arithmetic_logic_fsm (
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
);

    `include "../../constants.vinc"

    reg [3:0] state;

    // Internal logic
    always @(posedge clock or posedge reset) begin
        if (reset) begin
            state <= 4'b0000;
        end else begin
            case (state)
                4'b0000: begin
                    state <= 4'b0001;
                end
                4'b0001: begin
                    state <= 4'b0010;
                end
                4'b0010: begin
                    state <= 4'b0011;
                end
                4'b0011: begin
                    state <= 4'b0100;
                end
                4'b0100: begin
                    state <= 4'b0101;
                end
                4'b0101: begin
                    state <= 4'b0110;
                end
                4'b0110: begin
                    state <= 4'b0111;
                end
                4'b0111: begin
                    state <= 4'b1000;
                end
                4'b1000: begin
                    state <= 4'b1001;
                end
                4'b1001: begin
                    state <= 4'b1010;
                end
                4'b1010: begin
                    state <= 4'b1011;
                end
                4'b1011: begin
                    state <= 4'b1100;
                end
                4'b1100: begin
                    state <= 4'b1101;
                end
                4'b1101: begin
                    state <= 4'b1110;
                end
                4'b1110: begin
                    state <= 4'b1111;
                end
                4'b1111: begin
                    // Don't do anything here, just stall until reset
                    state <= 4'b1111;
                end
                default: begin
                    state <= 4'b0000;
                end
            endcase
        end
    end

    // Output logic
    // ALWAYS UPDATE ALL THE OUTPUTS SO THERE ARE NO LATCHES
    always @(state) begin
        flags_write_enable = 0;
        regEnable = 0;
        opcode = 0;
        muxAsel = 0;
        muxBsel = 0;
        regloadEnable = 0;
        regload = 0;
        readout_reg_selector = 0;

        case (state)
            4'b0000: begin  // nothing
                regEnable = 0;
                regloadEnable = 0;
                opcode = 0;
                muxAsel = 0;
                muxBsel = 0;
                flags_write_enable = 0;
                readout_reg_selector = 0;
            end
            4'b0001: begin  // load into r0
                regEnable = 0;
                regEnable[0] = 1;
                regloadEnable = 1;
                regload = 16'b1010101010101010;
                opcode = 0;
                muxAsel = 0;
                muxBsel = 0;
                flags_write_enable = 0;
                readout_reg_selector = 0;
            end
            4'b0010: begin  // load into r1
                regEnable = 0;
                regEnable[1] = 1;
                regloadEnable = 1;
                regload = 16'b0101010101010101;
                opcode = 0;
                muxAsel = 0;
                muxBsel = 0;
                flags_write_enable = 0;
                readout_reg_selector = 0;
            end
            4'b0011: begin  // R2 = R0 AND R1
                regEnable = 0;
                regEnable[2] = 1;
                regloadEnable = 0;
                opcode = OP_AND;
                muxAsel = 4'b0000;
                muxBsel = 4'b0001;
                flags_write_enable = 0;
                regload = 16'b0000000000000000;
                readout_reg_selector = 1;
            end
            4'b0100: begin  // R3 = R0 OR R1
                regEnable = 0;
                regEnable[3] = 1;
                regloadEnable = 0;
                opcode = OP_OR;
                muxAsel = 4'b0000;
                muxBsel = 4'b0001;
                flags_write_enable = 0;
                regload = 16'b0000000000000000;
                readout_reg_selector = 2;
            end
            4'b0101: begin  // R4 = R3 - R1 
                regEnable = 0;
                regEnable[4] = 1;
                regloadEnable = 0;
                opcode = OP_SUB;
                muxAsel = 4'b0011;
                muxBsel = 4'b0001;
                flags_write_enable = 0;
                regload = 16'b0000000000000000;
                readout_reg_selector = 3;
            end
            4'b0110: begin  // R5 = IMM + R2
                regEnable = 0;
                regEnable[5] = 1;
                regloadEnable = 0;
                opcode = (OP_ADDI & ('hF00)) | ('h090);
                muxAsel = 4'b0000;
                muxBsel = 4'b0010;
                flags_write_enable = 0;
                regload = 16'b0000000000000000;
                readout_reg_selector = 4;
            end
            4'b0111: begin  // R6 = R5 XOR R4
                regEnable = 0;
                regEnable[6] = 1;
                regloadEnable = 0;
                opcode = OP_XOR;
                muxAsel = 4'b0101;
                muxBsel = 4'b0100;
                flags_write_enable = 0;
                regload = 16'b0000000000000000;
                readout_reg_selector = 5;
            end
            4'b1000: begin  // R9 = R6 + R7
                regEnable = 0;
                regEnable[9] = 1;
                regloadEnable = 0;
                opcode = OP_ADDU;
                muxAsel = 4'b0110;
                muxBsel = 4'b0111;
                flags_write_enable = 0;
                regload = 16'b0000000000000000;
                readout_reg_selector = 6;
            end
            4'b1001: begin  // R10 = R9 AND R2
                regEnable = 0;
                regEnable[10] = 1;
                regloadEnable = 0;
                opcode = OP_AND;
                muxAsel = 4'b1001;
                muxBsel = 4'b0010;
                flags_write_enable = 0;
                regload = 16'b0000000000000000;
                readout_reg_selector = 9;
            end
            4'b1010: begin  //R11 = R10 AND R9
                regEnable = 0;
                regEnable[11] = 1;
                regloadEnable = 0;
                opcode = OP_AND;
                muxAsel = 4'b1010;
                muxBsel = 4'b1001;
                flags_write_enable = 0;
                regload = 16'b0000000000000000;
                readout_reg_selector = 10;
            end
            4'b1011: begin  // R12 = R11 + 1
                regEnable = 0;
                regEnable[12] = 1;
                regloadEnable = 0;
                opcode = OP_ADDUI;
                muxAsel = 4'b1011;
                muxBsel = 4'b0000;
                flags_write_enable = 0;
                regload = 16'b0000000000000000;
                readout_reg_selector = 11;
            end
            4'b1100: begin  // R13 = R12 + R6
                regEnable = 0;
                regEnable[13] = 1;
                regloadEnable = 0;
                opcode = OP_ADDU;
                muxAsel = 4'b1100;
                muxBsel = 4'b0110;
                flags_write_enable = 0;
                regload = 16'b0000000000000000;
                readout_reg_selector = 12;
            end
            4'b1101: begin  //R14 = R13 + R6
                regEnable = 0;
                regEnable[14] = 1;
                regloadEnable = 0;
                opcode = OP_AND;
                muxAsel = 4'b1101;
                muxBsel = 4'b0000;
                flags_write_enable = 0;
                regload = 16'b0000000000000000;
                readout_reg_selector = 13;
            end
            4'b1110: begin  //R15 = R14 +  1111 0000
                regEnable = 0;
                regEnable[15] = 1;
                regloadEnable = 0;
                opcode = OP_ADDI;
                muxAsel = 4'b1110;
                muxBsel = 4'b0000;
                flags_write_enable = 0;
                regload = 16'b0000000000000000;
                readout_reg_selector = 14;
            end
            4'b1111: begin  // R15 AND R6 
                regEnable = 0;
                regEnable[15] = 1;
                regloadEnable = 0;
                opcode = OP_AND;
                muxAsel = 4'b1111;
                muxBsel = 4'b0110;
                flags_write_enable = 0;
                regload = 16'b0000000000000000;
                readout_reg_selector = 15;
            end
        endcase
    end

endmodule

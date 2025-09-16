// FSM (in this state) needs to handle:
// - Reg bank
//   - Write
// - ALU opcode
// - Rs, Rd selection

module fsm_container ();

    // Clock
    input wire clock;

    // Debug button
    input wire debug;

    // Debug data (for 7 segment display)
    output reg [7:0] data;

    // Regester files
    output reg [15:0] regEnable;
    output reg [1:0] srcDest;
    output reg [1:0] srcDest;

    output reg [15:0] opcode;

    always @(posedge clock) begin
        case (bcd)
            4'b0000: begin
                seven_seg = ~7'b0111111;
            end
            4'b0001: begin
                seven_seg = ~7'b0000110;
            end
            4'b0010: begin
                seven_seg = ~7'b1011011;
            end
            4'b0011: begin
                seven_seg = ~7'b1001111;
            end
            4'b0100: begin
                seven_seg = ~7'b1100110;
            end
            4'b0101: begin
                seven_seg = ~7'b1101101;
            end
            4'b0110: begin
                seven_seg = ~7'b1111101;
            end
            4'b0111: begin
                seven_seg = ~7'b0000111;
            end
            4'b1000: begin
                seven_seg = ~7'b1111111;
            end
            4'b1001: begin
                seven_seg = ~7'b1101111;
            end
            4'b1010: begin
                seven_seg = ~7'b1110111;
            end
            4'b1011: begin
                seven_seg = ~7'b1111100;
            end
            4'b1100: begin
                seven_seg = ~7'b0111001;
            end
            4'b1101: begin
                seven_seg = ~7'b1011110;
            end
            4'b1110: begin
                seven_seg = ~7'b1111001;
            end
            4'b1111: begin
                seven_seg = ~7'b1110001;
            end
            default: seven_seg = ~7'b0000000;
        endcase
    end

endmodule

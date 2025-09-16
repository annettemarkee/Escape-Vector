// 

module alu_reg_fsm (
    bcd,
    seven_seg
);

    // Clock
    input wire clock;

    // Debug data (for 7 segment display)
    output reg [7:0] data;

    // Regester files
    output reg [15:0] regEnable;
    output reg [1:0] srcDest;
    output reg [1:0] srcDest;

    output reg [15:0] opcode;

    reg [3:0] state;

    // Internal logic
    always @(posedge clock) begin
        case (y)
            4'b0000: begin
                y <= 4'b0001;
            end
            4'b0001: begin
                y <= 4'b0010;
            end
            4'b0010: begin
                y <= 4'b0011;
            end
            4'b0011: begin
                y <= 4'b0100;
            end
            4'b0100: begin
                y <= 4'b0101;
            end
            4'b0101: begin
                y <= 4'b0110;
            end
            4'b0110: begin
                y <= 4'b0111;
            end
            4'b0111: begin
                y <= 4'b1000;
            end
        endcase
    end

    // Output logic
    // ALWAYS UPDATE ALL THE OUTPUTS
    always @(y) begin

    end

endmodule

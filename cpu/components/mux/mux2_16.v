module mux2_16 (
    input [15:0] in0,
    input [15:0] in1,
    input sel,
    output reg [15:0] out
);
    always @* begin
        case (sel)
            4'd0: out = in0;
            4'd1: out = in1;
        endcase
    end
endmodule

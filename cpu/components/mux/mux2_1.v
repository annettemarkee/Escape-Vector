module mux2_1 (
    input wire in0,
    input wire in1,
    input wire sel,
    output reg out
);
    always @(*) begin
        case (sel)
            1'b0: out = a;
            1'b1: out = b;
        endcase
    end
endmodule

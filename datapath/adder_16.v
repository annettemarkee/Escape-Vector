module adder_16 (
    input  wire [15:0] a,
    input  wire [15:0] b,
    output wire [15:0] sum,
    output wire carry_out
);
    assign sum = a + b;
endmodule

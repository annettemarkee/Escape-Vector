/*
Simple Register that hold a value stored into it.
*/


module register (
    D_in,
    wEnable,
    reset,
    clk,
    r
);
    input [15:0] D_in;
    input clk, wEnable, reset;
    output reg [15:0] r;

    always @(posedge clk) begin
        if (reset) r <= 0;
        else begin
            if (wEnable) begin
                r <= D_in;
            end else begin
                r <= r;
            end
        end
    end
endmodule

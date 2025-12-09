module timer_direct (
    input wire clk,
    input wire reset,

    output reg [15:0] timer_out
);

    reg [15:0] divider;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            timer_out <= 0;
            divider   <= 0;
        end else begin
            divider <= divider + 1;
            // thousand times per second
            if (divider >= 50000) begin
                divider   <= 0;
                timer_out <= timer_out + 1;
            end
        end
    end

endmodule

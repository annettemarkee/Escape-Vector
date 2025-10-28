// A generic register, loads values on clock edge, reset not required
// Takes parameters for it's datasize

module generic_register_with_enable #(
    parameter DATA_WIDTH
    ) (
    input load,
    input reset,
    input enable,
    input [DATA_WIDTH-1:0] data_in,
    output [DATA_WIDTH-1:0] data_out
    );

    reg [DATA_WIDTH-1:0] data;

    always @(posedge load, posedge reset) begin
        if (reset) begin
            data <= 0;
        end else begin
            if (enable) begin
                data <= data_in;
            end
        end
    end

    assign data_out = data;

endmodule

/*
Simple Decoder for regbank enable selection.
*/


module decoder_4_16 (
    input [3:0] input_encoded,
    output reg [15:0] output_decoded
);

    always @(*) begin
        case (input_encoded)
            4'h0: output_decoded = 16'b0000000000000001;
            4'h1: output_decoded = 16'b0000000000000010;
            4'h2: output_decoded = 16'b0000000000000100;
            4'h3: output_decoded = 16'b0000000000001000;
            4'h4: output_decoded = 16'b0000000000010000;
            4'h5: output_decoded = 16'b0000000000100000;
            4'h6: output_decoded = 16'b0000000001000000;
            4'h7: output_decoded = 16'b0000000010000000;
            4'h8: output_decoded = 16'b0000000100000000;
            4'h9: output_decoded = 16'b0000001000000000;
            4'hA: output_decoded = 16'b0000010000000000;
            4'hB: output_decoded = 16'b0000100000000000;
            4'hC: output_decoded = 16'b0001000000000000;
            4'hD: output_decoded = 16'b0010000000000000;
            4'hE: output_decoded = 16'b0100000000000000;
            4'hF: output_decoded = 16'b1000000000000000;
            default: output_decoded = 16'b0000000000000000;
        endcase
    end


endmodule


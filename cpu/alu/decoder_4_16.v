// Simple decoder module, 16b wide

module decoder_4_16 (
    input [3:0] input_encoded,
    output [15:0] output_decoded
);

    assign input_int = (
        input_encoded[0] +
        input_encoded[1] * 2 +
        input_encoded[2] * 4 +
        input_encoded[3] * 8 +
    );

    // I'm sorry
    // Low input encoded number means in lsb part of output
    assign output_decoded = {
            {(15-input_int){1'b0}},
            1'b1,
            {(input_int){1'b0}}
        };

        // (15-x) + 1 + x = 16 :)

endmodule


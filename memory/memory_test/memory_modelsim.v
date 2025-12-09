module memory_modelsim ();

    reg clock;

    reg [15:0] data_in_a;
    reg [15:0] data_in_b;
    reg [15:0] addr_a;
    reg [15:0] addr_b;

    reg we_a;
    reg we_b;

    wire [15:0] data_out_a;
    wire [15:0] data_out_b;

    dual_port_ram memory (
        .data_in_a(data_in_a),
        .data_in_b(data_in_b),
        .addr_a(addr_a),
        .addr_b(addr_b),
        .we_a(we_a),
        .we_b(we_b),
        .clk(clock),
        .data_out_a(data_out_a),
        .data_out_b(data_out_b)
    );

    always begin
        clock = 1;
        #1;
        clock = 0;
        #1;
    end

    initial begin
        data_in_a = 0;
        data_in_b = 0;
        addr_a = 0;
        addr_b = 1;

        we_a = 0;
        we_b = 0;

        #1;

        if (data_out_a != 0) begin
            $display("data_out_a has unexpected output, 0 != %d", data_out_a);
        end

        if (data_out_b != 0) begin
            $display("data_out_a has unexpected output, 0 != %d", data_out_b);
        end

        data_in_a = 1;
        data_in_b = 2;

        we_a = 1;
        we_b = 1;

        #2;

        if (data_out_a != 1) begin
            $display("data_out_a has unexpected output, 1 != %d", data_out_a);
        end

        if (data_out_b != 2) begin
            $display("data_out_a has unexpected output, 2 != %d", data_out_b);
        end

        addr_a = 512;
        addr_b = 513;

        we_a   = 0;
        we_b   = 0;

        #2;

        if (data_out_a != 0) begin
            $display("data_out_a has unexpected output, 0 != %d", data_out_a);
        end

        if (data_out_b != 0) begin
            $display("data_out_a has unexpected output, 0 != %d", data_out_b);
        end

        $stop;
    end

endmodule


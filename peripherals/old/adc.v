module adc_top_test (
    input wire CLOCK_50,  // 50MHz system clocck

    // ADC interface pins (connect to LTC2308 breakout)
    output wire ADC_CONVST,
    output wire ADC_SCK,
    output wire ADC_SDI,
    input wire ADC_SDO,
    output wire adc_we,
    output wire [15:0] adc_addr,
    output reg [15:0] adc_data_out,
    output reg adc_req

    // debug
    //output wire [6:0] HEX0,
    // output wire [6:0] HEX1,
    // output wire [6:0] HEX2,
    // output wire [6:0] HEX3,
    // output wire [6:0] HEX4
    // output wire [6:0] HEX5
);

    wire measurment_done;
    reg clk_out;

    reg measure_start;
    reg [2:0] measure_ch;
    reg [2:0] ch_to_measure;


    assign adc_we = 1;  // always write

    wire [11:0] measured_data;
    // reg [15:0] counter;  // width depends on how long you want the period

    // parameter PERIOD = 500;  // pulse every 200 clock cycles

    // always @(posedge clk_out) begin
    //     if (counter == PERIOD-1) begin
    //         counter <= 0;
    //         measure_start <= 1'b1;  // pulse high for 1 clock
    //     end else begin
    //         counter <= counter + 1;
    //         measure_start <= 1'b0;  // keep low
    //     end
    // end

    localparam BASE_ADDR = 16'hA010;
    assign adc_addr = BASE_ADDR;


    reg RESET_N;

    initial begin
        RESET_N = 1;
        measure_ch = 0;
        ch_to_measure = 0;
    end

    reg [11:0] x1_val;
    reg [11:0] y1_val;
    reg [11:0] x2_val;
    reg [11:0] y2_val;

    always @(posedge clk_out or negedge RESET_N) begin
        adc_req <= 1'b1;

        if (!RESET_N) begin
            measure_start <= 0;
            x1_val <= 0;
            y1_val <= 0;
            x2_val <= 0;
            y2_val <= 0;
        end else begin
            measure_start <= 1'b0;
            adc_data_out  <= {x1_val[11:8], y1_val[11:8], x2_val[11:8], y2_val[11:8]};


            // capture data when conversion done
            if (measurment_done) begin
                if (measure_ch == 2) begin
                    x1_val <= measured_data;
                end else if (measure_ch == 3) begin
                    y1_val <= measured_data;
                end else if (measure_ch == 0) begin
                    x2_val <= measured_data;
                end else begin
                    y2_val <= measured_data;
                end
                measure_start <= 1'b1;  // pulse to start conversion
                if (ch_to_measure == 0) begin
                    ch_to_measure <= 1;
                end else if (ch_to_measure == 1) begin
                    ch_to_measure <= 2;
                end else if (ch_to_measure == 2) begin
                    ch_to_measure <= 3;
                end else begin
                    ch_to_measure <= 0;
                end
                measure_ch <= ch_to_measure;
            end
        end
        adc_req <= 1'b0;
    end

    always @(posedge CLOCK_50 or negedge RESET_N) begin
        if (!RESET_N) clk_out <= 1'b0;
        else clk_out <= ~clk_out;
    end

    adc_controller adc_test (
        .clk(clk_out),
        .measure_start(measure_start),
        .measure_ch(measure_ch),
        .measure_done(measurment_done),
        .measured_data(measured_data),


        .ADC_CONVST(ADC_CONVST),
        .ADC_SCK(ADC_SCK),
        .ADC_SDI(ADC_SDI),
        .ADC_SDO(ADC_SDO)
    );




    // Quick debug: display high bits of X on LEDs
    // bch_to_sev_seg seg_decoder_xvalue_0 (
    //     .bch(adc_data_out[15:12]),
    //     .seven_seg(HEX0)
    // );

    // bch_to_sev_seg seg_decoder_xvalue_1 (
    //     .bch(adc_data_out[15:12]),
    //     .seven_seg(HEX1)
    // );
    // bch_to_sev_seg seg_decoder_xvalue_2 (
    //     .bch(adc_data_out[11:8]),
    //     .seven_seg(HEX2)
    // );

    // bch_to_sev_seg seg_decoder_xvalue_3 (
    //         .bch(adc_data_out[7:4]),
    //         .seven_seg(HEX3)
    //     );

    // bch_to_sev_seg seg_decoder_xvalue_4 (
    //         .bch(adc_data_out[3:0]),
    //         .seven_seg(HEX4)
    //     );

    // bch_to_sev_seg seg_decoder_xvalue_5 (
    //         .bch(adc_data_out[11:8]),
    //         .seven_seg(HEX5)
    //     );

endmodule

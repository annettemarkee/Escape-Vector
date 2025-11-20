module adc_top_test (
    input wire CLOCK_50,     // 50MHz system clocck

    // ADC interface pins (connect to LTC2308 breakout)
    output wire ADC_CONVST,
    output wire ADC_SCK,
    output wire ADC_SDI,
    input  wire ADC_SDO,

    // debug
    output wire [6:0] HEX0,
    output wire [6:0] HEX1,
    output wire [6:0] HEX2,
    output wire [6:0] HEX3,
    output wire [6:0] HEX4,
    output wire [6:0] HEX5
);

reg clk_out;
wire measurment_done;

reg measure_start;
reg [2:0] measure_ch;
reg [2:0] ch_to_measure;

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

reg RESET_N;

initial begin
    RESET_N = 1;
    measure_ch = 1;
    ch_to_measure = 1;
end

reg [15:0] counter;
reg [11:0] x_val;
reg [11:0] y_val;
reg [11:0] z_val;
parameter PERIOD = 2000;
reg [9:0] settle_cnt = 0;

always @(posedge clk_out or negedge RESET_N) begin
    if (!RESET_N) begin
        counter <= 0;
        measure_start <= 0;
        x_val <= 0;
        y_val <= 0;
    end else begin
        if (counter == PERIOD-1) begin
            counter <= 0;
            measure_start <= 1'b1;        // pulse to start conversion
            if (ch_to_measure == 0) begin
                ch_to_measure <= 1;
            end else if (ch_to_measure == 1) begin
                ch_to_measure <= 2;
            end else begin
                ch_to_measure <= 0;
            end
            measure_ch <= ch_to_measure;
        end
        else begin
            counter <= counter + 1;
            measure_start <= 1'b0;
        end

        // capture data when conversion done
        if (measurment_done) begin
            if (measure_ch == 0) begin
                x_val <= measured_data;
            end else if (measure_ch == 1) begin
                y_val <= measured_data;
            end else begin
                z_val <= measured_data;
            end

            // settle_cnt <= 1000;   // wait ~400 clk_out cycles before switching for ADC to next channel
        end

        // // wait and then toggle channel
        // if (settle_cnt > 0)
        //     settle_cnt <= settle_cnt - 1;
        // else
        //     measure_ch <= ~measure_ch;

        // measure_ch <= ~measure_ch;    // toggle for next conversion
    end
end

always @(posedge CLOCK_50 or negedge RESET_N) begin
    if (!RESET_N)
        clk_out <= 1'b0;
    else
        clk_out <= ~clk_out;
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
bch_to_sev_seg seg_decoder_xvalue_0 (
    .bch(x_val[7:4]),
    .seven_seg(HEX0)
);

bch_to_sev_seg seg_decoder_xvalue_1 (
    .bch(x_val[11:8]),
    .seven_seg(HEX1)
);
bch_to_sev_seg seg_decoder_xvalue_2 (
    .bch(y_val[7:4]),
    .seven_seg(HEX2)
);

bch_to_sev_seg seg_decoder_xvalue_3 (
        .bch(y_val[11:8]),
        .seven_seg(HEX3)
    );

bch_to_sev_seg seg_decoder_xvalue_4 (
        .bch(z_val[7:4]),
        .seven_seg(HEX4)
    );

bch_to_sev_seg seg_decoder_xvalue_5 (
        .bch(z_val[11:8]),
        .seven_seg(HEX5)
    );

endmodule

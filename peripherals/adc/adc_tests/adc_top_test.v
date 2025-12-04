module adc_top_test (
    input wire CLOCK_50,     // 50MHz system clocck

    // ADC interface pins (connect to LTC2308 breakout)
    output wire ADC_CONVST,
    output wire ADC_SCK,
    output wire ADC_SDI,
    input  wire ADC_SDO,
    output reg [15:0] adc_data_out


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

reg adc_req;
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
    measure_ch = 0;
    ch_to_measure = 0;
end

reg [11:0] x1_val;
reg [11:0] y1_val;
reg [11:0] x2_val;
reg [11:0] y2_val;

reg [15:0] x1_val_num;
reg [15:0] y1_val_num;
reg [15:0] x2_val_num;
reg [15:0] y2_val_num;

reg [6:0] x1_val_off;
reg [6:0] y1_val_off;
reg [6:0] x2_val_off;
reg [6:0] y2_val_off;

reg [3:0] x1_val_fin;
reg [3:0] y1_val_fin;
reg [3:0] x2_val_fin;
reg [3:0] y2_val_fin;

// x1 1.26 - 1.82     1280 - 1800
// y1 2.84 - 4.46     2850 - 4095
// x2 1.36 - 1.99     1370 - 2000
// y2 2.82 - 3.78     2840 - 3760

always @(posedge clk_out or negedge RESET_N) begin

    if (!RESET_N) begin
        measure_start <= 0;
        x1_val <= 0;
        y1_val <= 0;
        x2_val <= 0;
        y2_val <= 0;
    end else begin
        measure_start <= 1'b0;

        x1_val_num <= (x1_val[11:0] - 640) * 16;
        y1_val_num <= (y1_val[11:0] - 1425) * 16;
        x2_val_num <= (x2_val[11:0] - 685) * 16;
        y2_val_num <= (y2_val[11:0] - 1425) * 16;

        x1_val_off <= x1_val_num / (900 - 640);
        y1_val_off <= y1_val_num / (2230 - 1425);
        x2_val_off <= x2_val_num / (1000 - 685);
        y2_val_off <= y2_val_num / (1880 - 1425);

        if (x1_val_off[6] == 1) begin 
            x1_val_fin <= 0;
        end else if (x1_val_off > 15) begin
            x1_val_fin <= 15;
        end else begin
            x1_val_fin <= x1_val_off[3:0];
        end

        if (y1_val_off[6] == 1) begin 
            y1_val_fin <= 0;
        end else if (y1_val_off > 15) begin
            y1_val_fin <= 15;
        end else begin
            y1_val_fin <= y1_val_off[3:0];
        end

        if (x2_val_off[6] == 1) begin 
            x2_val_fin <= 0;
        end else if (x2_val_off > 15) begin
            x2_val_fin <= 15;
        end else begin
            x2_val_fin <= x2_val_off[3:0];
        end

        if (y2_val_off[6] == 1) begin 
            y2_val_fin <= 0;
        end else if (y2_val_off > 15) begin
            y2_val_fin <= 15;
        end else begin
            y2_val_fin <= y2_val_off[3:0];
        end

        adc_data_out <= {
           x1_val_fin, y1_val_fin, x2_val_fin, y2_val_fin
        };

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
            measure_start <= 1'b1;        // pulse to start conversion
            if (ch_to_measure == 0) begin
                ch_to_measure <= 1;
            end else if (ch_to_measure == 1) begin
                ch_to_measure <= 2;
            end else if (ch_to_measure ==2) begin
                ch_to_measure <= 3;
            end else begin
                ch_to_measure <= 0;
            end
            measure_ch <= ch_to_measure;
        end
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

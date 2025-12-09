module adc_fsm (
    input  wire        CLOCK_50,      // system clock
    input  wire        reset,         // reset
    // ADC hardware
    output wire        ADC_CONVST,
    output wire        ADC_SCK,
    output wire        ADC_SDI,
    input  wire        ADC_SDO,
    // Outputs
    output reg         data_ready,    // high when a measurment done
    output reg  [ 1:0] data_channel,  // which channel is ready
    output reg  [47:0] data_value,
    output wire [ 6:0] HEX0,
    output wire [ 6:0] HEX1,
    output wire [ 6:0] HEX2
);

    reg clk_out;
    always @(posedge CLOCK_50) begin
        if (reset) clk_out <= 1'b0;
        else clk_out <= ~clk_out;
    end

    // Interface to ADC controller
    reg         measure_start;
    wire        measure_done;
    wire [11:0] measured_data;

    reg  [ 2:0] measure_ch;
    reg  [ 2:0] ch_to_measure;
    reg  [ 2:0] next_ch_to_measure;

    reg  [11:0] x1_val;
    reg  [11:0] y1_val;
    reg  [11:0] x2_val;
    reg  [11:0] y2_val;



    reg  [ 2:0] state;
    localparam S0_IDLE = 4'h0;
    localparam S1_START_MEASURE = 4'h1;
    localparam S2_STORE_DATA = 4'h2;

    initial begin
        measure_ch = 1;
        ch_to_measure = 1;
        next_ch_to_measure = ch_to_measure + 1;

    end

    // ========= Next state logic =========
    always @(posedge clk_out) begin
        if (reset) begin
            state <= S0_IDLE;
        end else begin
            case (state)
                S0_IDLE:          state <= S1_START_MEASURE;
                S1_START_MEASURE: if (measure_done) state <= S2_STORE_DATA;
                S2_STORE_DATA:    state <= S0_IDLE;
                default:          state <= S0_IDLE;
            endcase
        end
    end

    always @(posedge clk_out or posedge reset) begin
        if (reset) begin
            measure_start <= 0;
            measure_ch    <= 0;
            ch_to_measure <= 0;
            x1_val <= 0;
            y1_val <= 0;
            x2_val <= 0;
            y2_val <= 0;
            data_ready    <= 0;
            data_channel  <= 0;
            data_value    <= 0;
        end else begin
            measure_start <= 0;
            data_ready    <= 0;

            case (state)
                S0_IDLE: begin
                    // nothing special
                end

                S1_START_MEASURE: begin
                    measure_start <= 0;
                end

                S2_STORE_DATA: begin
                    case (measure_ch)
                        0: x1_val <= measured_data;
                        1: y1_val <= measured_data;
                        2: x2_val <= measured_data;
                        3: y2_val <= measured_data;
                    endcase

                    data_value    <= {x1_val, y1_val, x2_val, y2_val};
                    data_ready    <= 1;

                    measure_start <= 1'b1;  // pulse to start conversion

                    if (ch_to_measure == 0) begin
                        ch_to_measure <= 1;
                    end else if (ch_to_measure == 1) begin
                        ch_to_measure <= 2;
                    end else begin
                        ch_to_measure <= 0;
                    end
                    measure_ch <= ch_to_measure;
                end
            endcase
        end
    end

    // ========= ADC Controller Instance =========
    adc_controller adc_inst (
        .clk(clk_out),
        .measure_start(measure_start),
        .measure_ch(measure_ch),
        .measure_done(measure_done),
        .measured_data(measured_data),

        .ADC_CONVST(ADC_CONVST),
        .ADC_SCK(ADC_SCK),
        .ADC_SDI(ADC_SDI),
        .ADC_SDO(ADC_SDO)
    );

    // Quick debug: display high bits of X on LEDs
    bch_to_sev_seg seg_decoder_xvalue_0 (
        .bch(),
        .seven_seg(HEX0)
    );

    bch_to_sev_seg seg_decoder_xvalue_1 (
        .bch(data_value[27:24]),
        .seven_seg(HEX1)
    );
    bch_to_sev_seg seg_decoder_xvalue_2 (
        .bch(data_value[15:12]),
        .seven_seg(HEX2)
    );

    bch_to_sev_seg seg_decoder_xvalue_3 (
        .bch(data_value[3:0]),
        .seven_seg(HEX3)
    );

endmodule

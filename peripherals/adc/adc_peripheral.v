// Wrapper module to output specific channels for the ADC

module adc_peripheral (
    input  wire        CLOCK_50,     // system clock
    input  wire        reset,        // reset
    // ADC hardware
    output wire        ADC_CONVST,
    output wire        ADC_SCK,
    output wire        ADC_SDI,
    input  wire        ADC_SDO,
    // Outputs
    // output reg         data_ready,
    output reg  [15:0] adc_data_out
);

    wire [15:0] inst_out;


    reg  [ 1:0] state;

    localparam S0_IDLE = 2'h0;
    localparam S1_HOLD = 2'h1;
    // Next state logic
    always @(posedge CLOCK_50) begin
        if (reset) begin
            state <= S0_IDLE;
        end else begin
            case (state)
                S0_IDLE: state <= S1_HOLD;
                S1_HOLD: state <= S0_IDLE;
            endcase
        end
    end

    always @(posedge CLOCK_50 or posedge reset) begin
        if (reset) begin
            adc_data_out <= 0;
        end else begin
            case (state)
                S0_IDLE: begin
                    // nothing special
                end

                S1_HOLD: begin
                    adc_data_out <= inst_out;
                end
            endcase
        end
    end

    adc_top adc_inst (
        .CLOCK_50(CLOCK_50),

        .ADC_CONVST(ADC_CONVST),
        .ADC_SCK(ADC_SCK),
        .ADC_SDI(ADC_SDI),
        .ADC_SDO(ADC_SDO),

        .adc_data_out(inst_out)

    );

endmodule

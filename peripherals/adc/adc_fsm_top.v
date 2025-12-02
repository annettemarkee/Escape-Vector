module adc_fsm_top (
    input  wire        CLOCK_50,      // system clock
    input  wire        reset,       // reset
    // ADC hardware
    output wire        ADC_CONVST,
    output wire        ADC_SCK,
    output wire        ADC_SDI,
    input  wire        ADC_SDO,
    input wire         adc_granted,
    // Outputs
    // output reg         data_ready,
    output reg [15:0] adc_data_out,
    output reg        adc_req,
    output reg [15:0] adc_addr,
    output reg        adc_we,
    output reg        adc_done
);


    reg [2:0] state;

    localparam S0_IDLE     = 4'h0;
    localparam S1_REQUESTING= 4'h1;
    localparam S2_DELAY_GRANTED = 4'h2;
    localparam S3_GRANTED = 4'h3;
    localparam S4_DONE    = 4'h4;

    reg[1:0] sampling_delay;
    reg reset_delay;
    wire [15:0] inst_out;
    wire        inst_req;
    wire        inst_we;
    wire        isnt_addr;

    always @(posedge CLOCK_50 or posedge reset) begin
        if(reset) begin
            sampling_delay <= 2'b00;
        end else begin
            if(!reset_delay)begin
            sampling_delay <= sampling_delay + 1;
            end else begin
                sampling_delay <=0;
        end
        end
    end

    // Next state logic
    always @(posedge CLOCK_50) begin
        if (reset) begin
            state <= S0_IDLE;
    end else begin
            case (state)
            S0_IDLE:           state <= S1_REQUESTING;
            S1_REQUESTING:  if(adc_granted)state <= S2_DELAY_GRANTED;
            S2_DELAY_GRANTED: state <= S3_GRANTED;
            S3_GRANTED:     if(sampling_delay > 2) state <= S4_DONE;
            S4_DONE:           state <= S0_IDLE;
            default:  state <= S0_IDLE;
        endcase
    end
end

always @(posedge CLOCK_50 or posedge reset) begin
    if (reset) begin

        adc_data_out    <= 0;
        adc_req <= 0;
        adc_addr    <= 0;
        adc_we <= 0;
        reset_delay <= 0;
    end else begin
        case (state)
            S0_IDLE: begin
                // nothing special
            end

            S1_REQUESTING: begin
            adc_req <= 1;

            adc_data_out    <= 0;
            adc_addr    <= 0;
            adc_we <= 0;
            reset_delay <= 0;
            adc_done = 0;
            end

            S2_DELAY_GRANTED: begin
            adc_data_out <=  inst_out;
            adc_req <= 0;
            adc_addr    <= inst_req;
            adc_we <= inst_we;
            reset_delay <= 1;
            adc_done = 0;
            end

            S3_GRANTED: begin
            adc_data_out <=  inst_out;
            adc_req <= 0;
            adc_addr    <= inst_req;
            adc_we <= inst_we;
            reset_delay <= 0;
            adc_done = 0;
            end

            S4_DONE: begin
            adc_data_out <=  inst_out;
            adc_req <= 0;
            adc_addr    <= inst_req;
            adc_we <= inst_we;
            reset_delay <= 0;
            adc_done = 1;
            end
        endcase
    end
end

    adc_top_test adc_inst (
        .CLOCK_50(CLOCK_50),

        .ADC_CONVST(ADC_CONVST),
        .ADC_SCK(ADC_SCK),
        .ADC_SDI(ADC_SDI),
        .ADC_SDO(ADC_SDO),
        .adc_we(inst_we),
        .adc_addr(isnt_addr),
        .adc_data_out(inst_out),
        .adc_req(inst_req)
    );

endmodule

module adc_top (
    input wire CLOCK_50,      // 50 MHz system clock
    input wire RESET_N,       // Active-low reset button
    input wire ADC_DOUT,      // ADC serial data input (MISO)
    output wire ADC_SCLK,     // ADC serial clock (SCLK)
    output wire ADC_CS_N,     // ADC chip select
    output wire ADC_DIN,      // ADC serial data output (MOSI)
   // output reg [11:0] pot0,   // Reading from potentiometer 0
   // output reg [11:0] pot1,   // Reading from potentiometer 1
   // output reg data_ready      // High when new readings are ready

    output wire [6:0] HEX0,
    output wire [6:0] HEX1,
    output wire [6:0] HEX2,
    output wire [6:0] HEX3,
    output wire [6:0] HEX4,
    output wire [6:0] HEX5,
    output wire [1:0] LEDR
);


    // // Clock divider for ADC
    // reg clk_div;
    // always @(posedge CLOCK_50 or negedge RESET_N) begin
    //     if (!RESET_N)
    //         clk_div <= 0;
    //     else
    //         clk_div <= ~clk_div;
    // end

   // wire adc_sclk = clk_div;

    // 2. ADC control signals
    reg go;
    reg [2:0] chan = 3'b011; // Channel 0


    wire done;

    reg data_ready;

    reg [11:0] pot0, pot1;

    // ADC readings
    wire [11:0] reading0, reading1, reading2, reading3, reading4, reading5, reading6, reading7;


    adv_adc adc_inst (
        .clock(CLOCK_50),
        .reset(~RESET_N),
        .go(go),
        .sclk(ADC_SCLK),
        .cs_n(ADC_CS_N),
        .din(ADC_DIN),
        .dout(ADC_DOUT),
        .done(done),
        .chan(chan),
        .reading0(reading0),
        .reading1(reading1),
        .reading2(reading2),
        .reading3(reading3),
        .reading4(reading4),
        .reading5(reading5),
        .reading6(reading6),
        .reading7(reading7)
    );

    // -----------------------------
    // FSM: continuously read channel 0
    // -----------------------------
    always @(posedge CLOCK_50 or negedge RESET_N) begin
        if (!RESET_N) begin
            go <= 0;
            pot0 <= 12'd0;
        end else if (chan === 0) begin
            if (!go && !done) begin
                go <= 1; // start conversion
            end else if (done) begin
                pot0 <= reading0;
                go <= 0;
                //chan <= 3'b011; // switch to channel 3
            end 
        end else if (chan === 3) begin
            if (!go && !done) begin
                go <= 1; // start conversion
            end else if (done) begin
                pot0 <= reading0;
                go <= 0;
                //chan <= 3'b011; // switch to channel 3
            end 
        end
    end


    // Quick debug: display high bits of X on LEDs
bch_to_sev_seg seg_decoder_xvalue_0 (
        .bch(pot0[3:0]),
        .seven_seg(HEX0)
    );

bch_to_sev_seg seg_decoder_xvalue_1 (
        .bch(pot0[7:4]),
        .seven_seg(HEX1)
    );
bch_to_sev_seg seg_decoder_xvalue_2 (
        .bch(pot0[11:8]),
        .seven_seg(HEX2)
    );

bch_to_sev_seg seg_decoder_xvalue_3 (
        .bch(pot1[3:0]),
        .seven_seg(HEX3)
    );

bch_to_sev_seg seg_decoder_xvalue_4 (
        .bch(pot1[7:4]),
        .seven_seg(HEX4)
    );

bch_to_sev_seg seg_decoder_xvalue_5 (
        .bch(pot1[11:8]),
        .seven_seg(HEX5)
    );

    //assign ADC_SCLK = adc_sclk;

endmodule

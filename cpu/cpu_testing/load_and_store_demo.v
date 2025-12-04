/*
Run this to demo load and store instructions for Lab 4.
Instantiates cpu_top with asm->assembler output loaded into memory.
Outputs results to 7seg display.
*/

module load_and_store_demo (
    CLOCK_50,
    BTN_RESET,
    HEX0,
    HEX1,
    HEX2,
    HEX3,
    HEX4,
    HEX5,
    ADC_CONVST,
    ADC_SCK,
    ADC_SDI,
    ADC_SDO,
    HSYNC,
    VSYNC,
    VGA_CLK,
    VGA_BLANK_N,
    VGA_SYNC_N,
    RED,
    GREEN,
    BLUE
);

    // Inputs: Advance button, reset button
    input wire CLOCK_50;
    input wire BTN_RESET;

    // Buttons are HIGH and pressed to go LOW, so invert them
    //wire advance_inverted;
    wire reset_inverted;
    // assign advance_inverted = ~BTN_ADVANCE;
    assign reset_inverted = ~BTN_RESET;

    // Outputs: 7-seg display signals for each digit
    output wire [6:0] HEX0;
    output wire [6:0] HEX1;
    output wire [6:0] HEX2;
    output wire [6:0] HEX3;
    output wire [6:0] HEX4;
    output wire [6:0] HEX5;

    output wire ADC_CONVST;
    output wire ADC_SCK;
    output wire ADC_SDI;
    input  wire ADC_SDO;

    // VGA Out
    output wire HSYNC, VSYNC, VGA_CLK, VGA_BLANK_N, VGA_SYNC_N;
    output wire [7:0] RED, GREEN, BLUE;

    // Locals: CPU and RAM I/O
    // RAM In, CPU Out
    wire [15:0] data_in_a, data_in_b;
    wire [15:0] addr_a, addr_b;
    wire write_enable_a;
    wire write_enable_b;

    //adc
    wire [15:0] adc_data;

    // RAM Out, CPU In
    wire [15:0] data_out_a, data_out_b;

    // FSM Out
    wire [15:0] register_debug_data;

    //PC Out
    wire [15:0] pc_debug_data;

    //dummy for reguest
    wire dummy_for_request;

    // Instantiate memory
    dual_port_ram ram_internal (
        .data_in_a(data_in_a),
        .data_in_b(data_in_b),
        .addr_a(addr_a),
        .addr_b(addr_b),
        .we_a(write_enable_a),
        .we_b(write_enable_b),
        .clk(CLOCK_50),
        .data_out_a(data_out_a),
        .data_out_b(data_out_b)
    );


    cpu_top cpu_internal (
        .clock(CLOCK_50),
        .reset(reset_inverted),
        .memory_port_a_in(data_in_a),
        .memory_port_a_out(data_out_a),
        .memory_port_a_address(addr_a),
        .memory_port_a_enable(write_enable_a),
        .adc_data(adc_data),

        // First 6 registers passed up for debugging
        .register_debug_data(register_debug_data),
        .current_pc(pc_debug_data)
    );

    adc_fsm_top adc_inst (
        .CLOCK_50(CLOCK_50),
        .reset(reset_inverted),

        .ADC_CONVST(ADC_CONVST),
        .ADC_SCK(ADC_SCK),
        .ADC_SDI(ADC_SDI),
        .ADC_SDO(ADC_SDO),
        .adc_data_out(adc_data),
    );

vga_top vga_inst (
        .CLOCK(CLOCK_50),
        .RESET(reset_inverted),
        .data_out_b(data_out_b),
        .addr_b(addr_b),
        .vga_write(write_enable_b),
        .HSYNC(HSYNC),
        .VSYNC(VSYNC),
        .VGA_CLK(VGA_CLK),
        .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N),
        .RED(RED),
        .GREEN(GREEN),
        .BLUE(BLUE),
        .vga_req(dummy_for_request)
    );

    // peripherals_top peripherals_internal (
    //     .clock(CLOCK_50),
    //     .reset(reset_inverted),

    //     // ADC
    //     .ADC_CONVST(ADC_CONVST),
    //     .ADC_SCK(ADC_SCK),
    //     .ADC_SDI(ADC_SDI),
    //     .ADC_SDO(ADC_SDO),

    //     // 7-seg output pins
    //     .HEX0(HEX0),
    //     .HEX1(HEX1),
    //     .HEX2(HEX2),
    //     .HEX3(HEX3),
    //     .HEX4(HEX4),
    //     .HEX5(HEX5),

    //     // Shared RAM port B signals
    //     .ram_addr_b(addr_b),
    //     .ram_data_in_b(data_in_b),
    //     .ram_data_out_b(data_out_b),
    //     .ram_we_b(write_enable_b),

    //     // VGA
    //     .HSYNC(HSYNC),
    //     .VSYNC(VSYNC),
    //     .VGA_CLK(VGA_CLK),
    //     .VGA_BLANK_N(VGA_BLANK_N),
    //     .VGA_SYNC_N(VGA_SYNC_N),
    //     .RED(RED),
    //     .GREEN(GREEN),
    //     .BLUE(BLUE)
    // );


    // This is just decoding the concatenated register 4lsb data of the first 6
    // registers. -- for debugging so we can readout on hardware
    // bch_to_sev_seg seg_decoder_pc_upper (
    //     .bch(pc_debug_data[7:4]),
    //     .seven_seg(HEX5)
    // );
    // bch_to_sev_seg seg_decoder_pc_lower (
    //     .bch(pc_debug_data[3:0]),
    //     .seven_seg(HEX4)
    // );
    // TODO: Change these to be the 4 memory locations
    // r0: 0xC8;
    // r1: 0xC9;
    // r2: 0xCA;
    // r3: 0xCB;
    // make sure to convert to verilog hex format! h'C8 etc
    // bch_to_sev_seg seg_decoder_register_0 (
    //     .bch(register_debug_data[3:0]),
    //     .seven_seg(HEX3)
    // );
    // bch_to_sev_seg seg_decoder_register_1 (
    //     .bch(register_debug_data[7:4]),
    //     .seven_seg(HEX2)
    // );
    // bch_to_sev_seg seg_decoder_register_2 (
    //     .bch(register_debug_data[11:8]),
    //     .seven_seg(HEX1)
    // );
    // bch_to_sev_seg seg_decoder_register_3 (
    //     .bch(register_debug_data[15:12]),
    //     .seven_seg(HEX0)
    // );

endmodule

/*
* Testbench for just running reg_to_reg_demo, we're just gonna peer inside the uut from sim
*/

`timescale 1ps/1ps

module load_and_store_demo_tb();

    // Inputs: Advance button, reset button
    reg CLOCK_50;
    reg BTN_RESET;

    // Buttons are HIGH and pressed to go LOW, so invert them
    //wire advance_inverted;
    wire reset_inverted;
    // assign advance_inverted = ~BTN_ADVANCE;
    assign reset_inverted = ~BTN_RESET;

    // Outputs: 7-seg display signals for each digit
    wire [6:0] HEX0;
    wire [6:0] HEX1;
    wire [6:0] HEX2;
    wire [6:0] HEX3;
    wire [6:0] HEX4;
    wire [6:0] HEX5;

    wire HSYNC, VSYNC, VGA_CLK, VGA_BLANK_N, VGA_SYNC_N;
    wire [7:0] RED, GREEN, BLUE;

    wire ADC_CONVST;
    wire ADC_SCK;
    wire ADC_SDI;

    reg ADC_SDO;

    // Locals: CPU and RAM I/O
    // RAM In, CPU Out
    wire [15:0] data_in_a, data_in_b;
    wire [15:0] addr_a, addr_b;
    wire write_enable_a;
    wire write_enable_b;

    // ADC
    wire [15:0] adc_data;
    // RAM Out, CPU In
    wire [15:0] data_out_a, data_out_b;

    // FSM Out
    wire [15:0] register_debug_data;

    //PC Out
    wire [15:0] pc_debug_data;

    //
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
    //     .ram_we_b(write_enable_b)
    // );

    integer i;

    initial begin
        BTN_RESET = 0;
        CLOCK_50 = 0;
        #1;
        CLOCK_50 = 1;
        #1;

        BTN_RESET = 1;
        CLOCK_50 = 0;
        #1;

        for (i = 0; i < 1000000; i = i +1) begin
            CLOCK_50 = 1; #1;
            CLOCK_50 = 0; #1;
            // $display("button advance: %d", CLOCK_50);
        end
    end


endmodule

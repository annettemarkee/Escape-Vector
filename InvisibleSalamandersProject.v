// Top level cpu module
// Holds Mem and cpu_top and peripherals

module InvisibleSalamandersProject (
    input clock,
    input reset,
    output wire ADC_CONVST,
    output wire ADC_SCK,
    output wire ADC_SDI,
    input  wire ADC_SDO,
    output wire [6:0] HEX0,
    output wire [6:0] HEX1,
    output wire [6:0] HEX2,
    output wire [6:0] HEX3,
    output wire [6:0] HEX4,
    output wire [6:0] HEX5
);

    /* TOC:
    * - CPU
    *     - alu_datapath
    *     - fsm_controller
    *     - PC
    * - Memory
    */

    // INSTANTIATE CPU_TOP
    cpu_top top (
        .clock(clock),
        .reset(reset),

        // Send mem port a to cpu to filter down
        .memory_port_a_in(memory_port_a_in),
        .memory_port_a_out(memory_port_a_out),
        .memory_port_a_address(memory_port_a_address),
        .memory_port_a_enable(memory_port_a_enable)
    );

    // INSTANTIATE MEM --------------------------------------------------------

    wire [15:0] memory_port_a_in;
    wire [15:0] memory_port_a_out;
    wire [15:0] memory_port_a_address;
    wire        memory_port_a_enable;
    wire [15:0] memory_port_b_in;   // TODO: Have peripherals and use this
    wire [15:0] memory_port_b_out;
    wire [15:0] memory_port_b_address;
    wire        memory_port_b_enable;
    // TODO: have peripherals
    //assign memory_port_b_in = 16'h0000;   // TODO: Have peripherals and use this
    //assign memory_port_b_address = 16'h0000;
    //assign memory_port_b_enable = 0;

    // INSTANTIATE PERIPHERALS --------------------------------------------------------
    peripherals_top peripherals (
        .clock(clock),
        .reset(reset),

        // ADC
        .ADC_CONVST(ADC_CONVST),
        .ADC_SCK(ADC_SCK),
        .ADC_SDI(ADC_SDI),
        .ADC_SDO(ADC_SDO),

        

        // Shared RAM port B signals
        .ram_addr_b(memory_port_b_address),
        .ram_data_in_b(memory_port_b_in),
        .ram_data_out_b(memory_port_b_out),
        .ram_we_b(memory_port_b_enable)
    );
    // Instantiate main memory block
    dual_port_ram main_memory (
        .clk(clock),
        // no reset lol hfgl

        .data_in_a(memory_port_a_in),
        .addr_a(memory_port_a_address),
        .data_out_a(memory_port_a_out),
        .we_a(memory_port_a_enable),

        .data_in_b(memory_port_b_in),
        .addr_b(memory_port_b_address),
        .data_out_b(memory_port_b_out),
        .we_b(memory_port_b_enable)
    );



endmodule

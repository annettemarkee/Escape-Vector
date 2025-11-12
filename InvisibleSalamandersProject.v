// Top level cpu module
// Holds Mem and cpu_top and peripherals

module InvisibleSalamandersProject (
    input clock,
    input reset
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
    assign memory_port_b_in = 16'h0000;   // TODO: Have peripherals and use this
    assign memory_port_b_address = 16'h0000;
    assign memory_port_b_enable = 0;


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

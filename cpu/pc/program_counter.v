// Module which holds the program counter, and contains all the arithmetic and muxes for pc math

module program_counter (
    input clock,
    input reset,
    input increment_enable,
    input pc_mux_sel, // select between increment and offset
    input [15:0] next_pc_offset, // for jumps/branches
    output [15:0] current_pc
);

    // TODO: Change this to handle more than single increments (We're ignoring
    // next_pc_offset for now)

    // instantiate a regular register

    wire [15:0] current_pc_plus_one;
    wire [15:0] current_pc_plus_offset;
    wire [15:0] pc_mux_out;

    generic_register #(
        .DATA_WIDTH (16)
    ) pc_register (
        .clock(clock),
        .reset(reset),
        .enable(increment_enable),
        .data_in(pc_mux_out),
        .data_out(current_pc)
    );

    mux2_16 pc_mux (
        .in0(current_pc_plus_one),
        .in1(current_pc_plus_offset),
        .sel(pc_mux_sel),
        .out(pc_mux_out)
    );

    assign current_pc_plus_one = current_pc + 16'h0001;
    assign current_pc_plus_offset = current_pc + next_pc_offset;

endmodule

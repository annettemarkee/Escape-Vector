// Module which holds the program counter, and contains all the arithmetic and muxes for pc math

module program_counter (
    input clock,
    input reset,
    input increment_enable,
    input [15:0] next_pc_offset, // for jumps/branches
    output [15:0] current_pc
);

    // TODO: Change this to handle more than single increments (We're ignoring
    // next_pc_offset for now)

    // instantiate a regular register

    wire [15:0] current_pc_plus_one;

    generic_register #(
        .DATA_WIDTH (16)
    ) pc_register (
        .clock(clock),
        .reset(reset),
        .enable(increment_enable),
        .data_in(current_pc_plus_one),
        .data_out(current_pc)
    );

    assign current_pc_plus_one = current_pc + 16'h0001;

    // TODO: instantiate real adder

    // Adder for pc
    // // THIGNS HAVE CHANGED DONT TRUST THIS
    // adder16 pc_plus_one (
    //     .a(pc_out),
    //     .b(16'd1),
    // // THIGNS HAVE CHANGED DONT TRUST THIS
    //     .sum(pc_adder_to_mux),
    // );

    // adder16 pc_plus_k (
    // // THIGNS HAVE CHANGED DONT TRUST THIS
    //     .a(pc_adder),
    //     .b(),
    //     .sum(pc_plus_k_to_mux),
    // // THIGNS HAVE CHANGED DONT TRUST THIS
    // );

    // // THIGNS HAVE CHANGED DONT TRUST THIS
    // mux2_1 pc_mux_one(
    //     .a(pc_adder_to_mux),
    //     .b(pc_plus_k_to_mux),
    //     .sel(pc_mux_sel),
    //     .out(pc_mux_out)
    // );
endmodule

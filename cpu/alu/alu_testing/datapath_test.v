module datapath_test ();

    `include "../../constants.vinc"

    reg clock;
    reg reset;

    wire [15:0] display;
    reg [3:0] readout_reg_selector;

    reg [15:0] regEnable;
    reg [3:0] muxAsel;
    reg [3:0] muxBsel;

    // NOTE: 12 bits here, we truncate the bottom 4
    reg [11:0] opcode;

    reg flags_write_enable;

    // DEBUG
    reg regloadEnable;
    reg [15:0] regload;

    reg [15:0] r0, r1, r2, r3, r4, r5, r6, r7, r8, r9, r10, r11, r12, r13, r14, r15;

    wire [15:0] mux_out;
    reg  [ 3:0] mux_sel;

    mux16_16 mux (
        r0,
        r1,
        r2,
        r3,
        r4,
        r5,
        r6,
        r7,
        r8,
        r9,
        r10,
        r11,
        r12,
        r13,
        r14,
        r15,
        mux_sel,
        mux_out
    );

    alu_datapath alu_internal (
        clock,
        reset,  // passed through to stateful components
        flags_write_enable,  // controls if the alu's flags output is written to flags register
        regEnable,  // selector bits for what register(s) to write to
        opcode,  // 12b opcode
        muxAsel,
        muxBsel,  // selector bits for what register to pass to the alu
        regloadEnable,  // DEBUG: allows an arbitrary write to register
        regload,  // DEBUG: regloadEnable usurps input to regbank0
        readout_reg_selector,
        display
    );

    always begin
        clock = 1;
        #1;
        clock = 0;
        #1;
    end

    initial begin

        reset = 1;

        #2;

        reset = 0;

        r0 = 1;
        r1 = 8;

        mux_sel = 0;

        #2;

        if (mux_out != 1) begin
            $display("Mux has unexpected output, 1 != %d", mux_out);
        end

        mux_sel = 1;

        #2;

        if (mux_out != 8) begin
            $display("Mux has unexpected output, 8 != %d", mux_out);
        end

        #1;

        // Load 1 into register 0
        flags_write_enable = 0;
        regEnable = 'b0000000000000001;
        opcode = 'b000000000000;
        muxAsel = 'b0000;
        muxBsel = 'b0000;
        regloadEnable = 1;
        regload = 'b0000000000000001;
        readout_reg_selector = 'b0000;

        #2;

        if (display != 1) begin
            $display("Display has unexpected output, 1 != %d", mux_out);
        end

        // Load 2 into register 1
        flags_write_enable = 0;
        regEnable = 'b0000000000000010;
        opcode = 'b000000000000;
        muxAsel = 'b0000;
        muxBsel = 'b0000;
        regloadEnable = 1;
        regload = 'b0000000000000010;
        readout_reg_selector = 'b0001;


        #2;

        if (display != 2) begin
            $display("Display has unexpected output, 2 != %d", mux_out);
        end

        // Add 1 + 2 into r2
        flags_write_enable = 0;
        regEnable = 'b0000000000000100;
        opcode = OP_ADD;
        muxAsel = 'b0000;
        muxBsel = 'b0001;
        regloadEnable = 0;
        regload = 'b0000000000000000;
        readout_reg_selector = 'b0010;

        #2;

        if (display != 3) begin
            $display("Display has unexpected output, 3 != %d", mux_out);
        end

        #2;

        $stop;
    end

endmodule

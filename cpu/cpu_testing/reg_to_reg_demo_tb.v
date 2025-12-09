/*
* Testbench for just running reg_to_reg_demo, we're just gonna peer inside the uut from sim
*/

module reg_to_reg_demo_tb ();

    reg btn_advance;
    reg btn_reset;
    wire [6:0] hex0;
    wire [6:0] hex1;
    wire [6:0] hex2;
    wire [6:0] hex3;
    wire [6:0] hex4;
    wire [6:0] hex5;


    reg_to_reg_demo uut (
        .BTN_ADVANCE(btn_advance),
        .BTN_RESET(btn_reset),
        .HEX0(hex0),
        .HEX1(hex1),
        .HEX2(hex2),
        .HEX3(hex3),
        .HEX4(hex4),
        .HEX5(hex5)
    );

    integer i;

    initial begin

        btn_reset   = 0;
        btn_advance = 0;
        #1;
        btn_advance = 1;
        #1;

        btn_reset   = 1;
        btn_advance = 0;
        #1;

        for (i = 0; i < 1000; i = i + 1) begin
            btn_advance = 1;
            #1;
            btn_advance = 0;
            #1;
            $display("button advance: %d", btn_advance);
        end

    end
endmodule

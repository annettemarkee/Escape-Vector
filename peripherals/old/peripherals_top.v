module peripherals_top (
    input wire clock,
    input wire reset,

    // ADC
    // input  wire [15:0] adc_addr,
    // input  wire [15:0] adc_data,
    // input  wire        adc_we,
    output wire ADC_CONVST,
    output wire ADC_SCK,
    output wire ADC_SDI,
    input  wire ADC_SDO,

    // 7-seg output pins
    output wire [6:0] HEX0,
    output wire [6:0] HEX1,
    output wire [6:0] HEX2,
    output wire [6:0] HEX3,
    output wire [6:0] HEX4,
    output wire [6:0] HEX5,

    output wire HSYNC,
    VSYNC,
    VGA_CLK,
    VGA_BLANK_N,
    VGA_SYNC_N,
    output wire [7:0] RED,
    GREEN,
    BLUE,



    // VGA
    // input  wire        vga_req,
    // input  wire [15:0] vga_addr,
    // input  wire [15:0] vga_data,
    // input  wire        vga_we,
    // output wire        vga_grant,

    // hex display
    // input  wire        hex_display_req,
    // input  wire [15:0] hex_display_addr,
    // output wire [15:0] hex_display_grant,
    // input  wire        hex_display_we,
    // output wire [15:0] hex_display_grant,

    // Shared RAM port B signals
    output reg  [15:0] ram_addr_b,
    output reg  [15:0] ram_data_in_b,
    input  wire [15:0] ram_data_out_b,
    output reg         ram_we_b
);

    // ADC
    wire        adc_req;
    wire [15:0] adc_addr;
    wire [15:0] adc_data;
    wire        adc_we;
    wire        adc_done;

    // VGA
    wire        vga_req;
    wire [15:0] vga_addr;
    wire [15:0] vga_data;
    wire        vga_we;
    reg         vga_grant;
    wire        vga_done;

    localparam ID_ADC = 0;
    localparam ID_HEX = 1;
    localparam ID_VGA = 2;
    localparam ID_TIMER = 3;

    reg  [ 1:0] last_granted;  // holds the last granted

    reg  [ 1:0] recency                                  [2:0];

    // Hex display
    wire        hex_display_req;
    wire [15:0] hex_display_addr;
    //wire [15:0] hex_display_data;
    wire        hex_display_we;
    wire        hex_done;

    // time track
    wire        time_track_req;
    wire [15:0] time_track_addr;
    wire        time_track_we;
    wire        time_track_done;
    reg         time_track_grant;
    wire [15:0] time_data_out;

    reg         hex_display_grant;
    reg         adc_display_grant;


    // VGA has higher priority
    always @(posedge clock or posedge reset) begin
        if (reset) begin
            last_granted      <= ID_VGA;  // default
            ram_addr_b        <= 0;
            ram_data_in_b     <= 0;
            ram_we_b          <= 0;
            hex_display_grant <= 0;
            adc_display_grant <= 0;

            // recency[0] <= 0;
            // recency[1] <= 0;
            // recency[2] <= 0;

        end else begin
            if((adc_display_grant && adc_done) || (hex_display_grant && hex_done) ||
            (vga_grant && vga_done) || (time_track_grant && time_track_done )|| (!adc_display_grant && !hex_display_grant && !vga_grant && !time_track_grant)) begin
                $display("yolo");
                if (vga_req && (last_granted != ID_VGA)) begin
                    // Grant VGA access
                    ram_addr_b        <= vga_addr;
                    ram_data_in_b     <= vga_data;
                    ram_we_b          <= vga_we;
                    adc_display_grant <= 0;
                    hex_display_grant <= 0;
                    vga_grant         <= 1;
                    time_track_grant  <= 0;
                    last_granted      <= ID_VGA;
                end else if (adc_req && (last_granted != ID_ADC)) begin
                    //Grant ADC access if VGA is not requesting
                    ram_addr_b        <= adc_addr;
                    ram_data_in_b     <= adc_data;
                    ram_we_b          <= adc_we;

                    adc_display_grant <= 1;
                    hex_display_grant <= 0;
                    vga_grant         <= 0;
                    time_track_grant  <= 0;
                    last_granted      <= ID_ADC;

                    // // update recency
                    // recency[2] <= recency[1];
                    // recency[1] <= recency[0];
                    // recency[0] <= ID_ADC;
                end else if (hex_display_req && (last_granted != ID_HEX)) begin
                    // Grant HEX display access if no other requests
                    ram_addr_b        <= hex_display_addr;
                    ram_data_in_b     <= 0;  // Not writing data from HEX display
                    ram_we_b          <= hex_display_we;

                    adc_display_grant <= 0;
                    hex_display_grant <= 1;
                    vga_grant         <= 0;
                    time_track_grant  <= 0;

                    last_granted      <= ID_HEX;

                end else if (time_track_req && (last_granted != ID_TIMER)) begin
                    ram_addr_b        <= time_track_addr;
                    ram_data_in_b     <= time_data_out;
                    ram_we_b          <= time_track_we;

                    adc_display_grant <= 0;
                    hex_display_grant <= 0;
                    time_track_grant  <= 1;
                    vga_grant         <= 0;

                    last_granted      <= ID_TIMER;
                end else begin
                    // No rquests
                    ram_we_b          <= 0;

                    hex_display_grant <= 0;
                    adc_display_grant <= 0;
                    time_track_grant  <= 0;
                    vga_grant         <= 0;
                end
            end
        end
    end

    // ADC INSTANCE
    adc_fsm_top adc_inst (
        .CLOCK_50(clock),

        .ADC_CONVST(ADC_CONVST),
        .ADC_SCK(ADC_SCK),
        .ADC_SDI(ADC_SDI),
        .ADC_SDO(ADC_SDO),
        .adc_data_out(adc_data),
        .reset(reset),
        .adc_addr(adc_addr),
        .adc_granted(adc_display_grant),
        .adc_we(adc_we),
        .adc_done(adc_done),

        .adc_req(adc_req)
    );

    hex_display hex_display_inst (
        .clk  (clock),
        .reset(reset),

        .hex_display_req(hex_display_req),
        .hex_display_grant(hex_display_grant),
        .hex_display_addr(hex_display_addr),
        .ram_data_out_b(ram_data_out_b),
        .hex_display_we(hex_display_we),
        .hex_done(hex_done),

        .HEX0(HEX0),
        .HEX1(HEX1),
        .HEX2(HEX2),
        .HEX3(HEX3),
        .HEX4(HEX4),
        .HEX5(HEX5)
    );

    // VGA INSTANCE
    // Inputs: Clock, Reset, vga_grant
    // Outputs: HSYNC, VSYNC, bright, hCount, vCount, vga_req, vga_done

    vga_top vga_inst (
        .CLOCK(clock),
        .RESET(reset),
        .vga_grant(vga_grant),
        .data_out_b(ram_data_out_b),
        .addr_b(vga_addr),
        .vga_req(vga_req),
        .vga_req_done(vga_done),
        .HSYNC(HSYNC),
        .VSYNC(VSYNC),
        .VGA_CLK(VGA_CLK),
        .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N),
        .RED(RED),
        .GREEN(GREEN),
        .BLUE(BLUE)
    );

    // TIMER INSTANCE
    time_tracker time_inst (
        .clk(clock),
        .reset(reset),
        .time_track_req(time_track_req),
        .time_track_addr(time_track_addr),
        .time_track_grant(time_track_grant),
        .time_track_done(time_track_done),
        .time_track_we(time_track_we),
        .time_data_out(time_data_out)
    );

endmodule

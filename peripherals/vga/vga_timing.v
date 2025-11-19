/*
Generates timing signals (horizontal and vertical sync)
*/
module vga_timing (
    // Inputs from FPGA
    input wire clock, reset,
    // Outputs to VGA_DISPLAY
    output wire hSync, vSync,
    // Outputs to vga_colors
    output wire isDrawing,
    output wire [9:0] hCount, vCount
);

    // -- -- System Parameters
    localparam HI = 1;
    localparam LO = 0;

    // -- -- State Parameters
    reg [2:0] state;
    localparam [2:0] S0_frameStart          = 3'b000;
    localparam [2:0] S1_first_hBackPorch    = 3'b001;
    localparam [2:0] S2_first_vBackPorch    = 3'b010;
    localparam [2:0] S3_DRAW        = 3'b011;
    localparam [2:0] S6_hBackPorch = 3'b100;
    localparam [2:0] S5_FRAME_END   = 3'b101;
    localparam [2:0] S6 = 3'b110;
    localparam [2:0] S7 = 3'b111;

    // -- -- Display Parameters
    localparam DISPLAY_WIDTH        = 1920;
    localparam DISPLAY_HEIGHT       = 1080;

    // Horizontal
    localparam HMAX                 = DISPLAY_WIDTH  - 1; // for hCount
        // Blanking tick counts
        // TODO: these might be off due to starting at 0
        localparam hSyncDuration        = 44;
        localparam hBackPorchDuration   = 148;
        localparam hFrontPorchDuration  = 88;
        // Tick thresholds
            localparam hSyncEnd         = hSyncDuration;
            localparam hBackPorchEnd    = hSyncEnd + hBackPorchDuration;
            localparam hFrontPorchEnd   = hBackPorchEnd + hFrontPorchDuration;
            // Blanking is 0-279, needs 8 bits to fit
            reg [7:0] hBlank;

    // Vertical
    localparam VMAX                 = DISPLAY_HEIGHT - 1;
        // Blanking tick counts
        localparam vSyncDuration         = 5;
        localparam vBackPorchDuration    = 36;
        localparam vFrontPorchDuration   = 4;
        // Tick thresholds
            localparam vSyncEnd          = vSyncDuration;
            localparam vBackPorchEnd     = vSyncEnd + vBackPorchDuration;
            localparam vFrontPorchEnd    = vBackPorchEnd + vFrontPorchDuration;
            // Blanking is 0-44, needs 6 bits to fit
            reg [5:0] vBlank;

    // -- -- State Selection
    always @(posedge clock) begin

        // Reset button draws a new frame
        if(reset) begin
            state <= S0_frameStart;
        end

        case (state)

            // S0
            // zero all stored values
            // immediately proceed to S1
            S0_frameStart: begin
                state <= S1_first_hBackPorch;
            end

            // S1
            // wait for front porches, just in case
            // hFrontPorch is longer than vFrontPorch
            S1_first_hFrontPorch: begin
                if (hBlank < hFrontPorchDuration) begin
                    state <= S1_first_hBackPorch;
                end else begin
                    state <= S2_first_vFrontPorch;
                end
            end

            // S2
            // wait for other front porch
            S2_first_vFrontPorch: begin
                if (vBlank < vFrontPorchDuration) begin
                    state <= S1_first_hBackPorch;
                end else begin
                    state <= S3;
                end
            end

            // S3
            // Zero everything out again
            // Pulse both syncs
            // Get to (0,0)
            S3_first_sync: begin
                if (vBlank...)
            // At the start, pulse to (0,0)
            // vSync and hSync on, for as long as they both need


            // hBackPorch is longer than vBackPorch
            // S1: release hSync, let hBackPorch start ticking down
            S1_first_hBackPorch: begin
                if (vBlank < vSyncEnd) begin
                    state <= S1_first_hBackPorch;
                end else begin
                    state < S2_first_vBackPorch;
                end
            end

            // S2: release vSync, let vBackPorch and hBackPorch finish
            S2_first_vBackPorch: begin
                // maintain state for full vertical back porch duration
                if (vBlank < vBackPorchEnd) begin
                    // maintain state for full horiz back porch duration
                    state <= S2_first_vBackPorch;
                end else begin
                    state <= S3_DRAW;
                end
            end

            // S3: both porches are finished, we're ready to draw pixel (0,0)
            S3_draw: begin
                // maintain state for full hSync pulse duration
                if (hBlank < hSyncEnd) begin
                    state <= S3_draw;
                end else begin
                    state <= S4_hBackPorch;
                end
            end

            // S4: draw finished, enter horiz front porch
            S4_hBackPorch: begin
                if (hBlank < hBackPorchEnd) begin
                    // maintain state for full horiz back porch duration
                    state <= S4_hBackPorch;
                end else begin
                    state <= S3_DRAW;
                end
            end

            // S5: new row, decide what to do
            // if we've still got rows, go to S6
            // if we're done, go to S0
            S5_rowEnd: begin
            end

            // S6: new row, pulse only hSync
            S5_hSync: begin
                // TODO: should max be HMAX or DISPLAY_WIDTH?
                if (hCount < HMAX) begin
                    // maintain state for full row width
                    state <= S3_DRAW;
                end else begin
                    state <= S6_hBackPorch;
                end
            end

            // S6: new row, h back porch
            S6_hBackPorch: begin
                if (hBlank < hFrontPorchEnd) begin
                    // maintain state for full horiz front porch duration
                    state <= S6_hBackPorch;
                end else begin
                    state <= S7_vBackPorch;
                end
            end

            // From here, we can return to S3
            // If all rows are finished, go to S7

            // S7: image finished, enter vertical back porch
            S7_vBackPorch: begin
                // if there are more rows below, keep going
                // TODO: should max be VMAX or DISPLAY_HEIGHT?
                if (vCount < VMAX) begin
                    state <= S3_draw;
                end else begin
                    state <= S7_vertEnd;
                end
            end

            // after this, return to S0

            // At the end of all rows, wait for vert front porch
            S7_vertEnd: begin
                if (vCount < vFrontPorchEnd) begin
                    // maintain state for full vert front porch duration
                    state <= S7_vertEnd;
                end else begin
                    state <= S0_frameStart;
                end
            end

            default:            state <= S0_frameStart;
        endcase
    end

    // -- -- State Actions
    always @(state) begin

        case(state)
            //
            S0_frameStart: begin
                hSync       <= HI;  // passively HI
                vSync       <= HI;  // passively HI
                isDrawing   <= LO;  // passively LO
                hCount      <= 0;   // left side
                vCount      <= 0;   // top side
                hBlank      <= 0;   // no blank ticks yet
                vBlank      <= 0;   // no blank ticks yet
            end

            S2_first_vBackPorch: begin
                hSync       <= HI;  // passively HI
                vSync       <= HI;  // passively HI
                isDrawing   <= LO;  // passively LO
                hCount      <= 0;   // left side
                vCount      <= 0;   // top side
                hBlank      <= 0;   // no blank ticks yet
                vBlank      <= 0;   // no blank ticks yet
            end

            S3_draw: begin
                hSync       <= LO;      // active-low pulse to start row
                vSync       <= HI;
                isDrawing   <= LO;
                hCount      <= hCount;  // counts are maintained
                vCount      <= vCount;
                hBlank      <= hBlank + 1;  // horiz ticks start incrementing
                vBlank      <= vBlank;      // vert ticks maintained
            end

            S4_hBackPorch: begin
                hSync       <= HI;      // active-low pulse ends
                vSync       <= HI;
                isDrawing   <= LO;
                hCount      <= hCount;  // counts are maintained
                vCount      <= vCount;
            end

            S3_DRAW: begin
                hSync       <= HI;
                vSync       <= HI;
                isDrawing   <= HI;          // drawing occurs
                hCount      <= hCount + 1;  // count each pixel
                vCount      <= vCount;
            end

            S6_hBackPorch: begin
                // display ends
                // front porch begins
            end

            S5_FRAME_END: begin
                // all rows over
                // vsync occurs
            end
        endcase

    // VGA display beam moves right and down
        // Horizontal sync returns it to the left
        // Vertical sync returns it to the top

    // Beam moves at a fixed rate (monitor refresh rate)
        // Track location by counting clock ticks after hSync and vSync

    // Back porch: after hSync, you must wait x ticks to draw
        // This gives the bar time to return to the left

    // Front porch: after each row, you must wait x ticks
        // This gives bar time to move to next row
            // THEN hSync again

endmodule

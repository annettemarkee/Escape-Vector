/*
Generates timing signals (horizontal and vertical sync)
*/
module vga_timing (
    // Inputs from FPGA
    input wire pixelClock, reset,
    // Outputs to VGA_DISPLAY
    output reg HSYNC, VSYNC,
    // Outputs to vga_colors
    output wire isDrawing,
    output reg [10:0] hCount, vCount
);

    // Local Variables
    reg lineComplete;

    reg [2:0] hState, vState;
    // assign isDrawing = (hState == H1_draw) && (vState == V1_draw);
    assign isDrawing = (hCount < DRAW_WIDTH) && (vCount < DRAW_HEIGHT);

    reg [7:0] hBlank; // Horizontal blanking is 0-159, needs 8 bits to fit
    reg [5:0] vBlank; // Vertical blanking is 0-44, needs 6 bits to fit

    // -- -- State Parameters
    // Horizontal States
    localparam [2:0] H0_lineStart   = 3'b000;
    localparam [2:0] H1_draw        = 3'b001;
    localparam [2:0] H2_front       = 3'b010;
    localparam [2:0] H3_sync        = 3'b011;
    localparam [2:0] H4_back        = 3'b100;

    // Vertical States
    localparam [2:0] V0_frameStart  = 3'b000;
    localparam [2:0] V1_draw        = 3'b001;
    localparam [2:0] V2_front       = 3'b010;
    localparam [2:0] V3_sync        = 3'b011;
    localparam [2:0] V4_back        = 3'b100;

    // -- -- Display Parameters
    // 640x480
    localparam MONITOR_WIDTH        = 640;
    localparam MONITOR_HEIGHT       = 480;

    localparam DRAW_WIDTH           = MONITOR_WIDTH - 1;
    localparam DRAW_HEIGHT          = MONITOR_HEIGHT - 1;

    // Horizontal
    localparam hSyncTime            = 96;
    localparam hFrontTime           = 16;
    localparam hBackTime            = 48;
    localparam hRowTime             = DRAW_WIDTH + hSyncTime + hFrontTime + hBackTime;

    // Vertical
    localparam vSyncTime            = 2;
    localparam vFrontTime           = 10;
    localparam vBackTime            = 33;
    localparam vFrameTime           = DRAW_HEIGHT + vSyncTime + vFrontTime + vBackTime;

    // Simple counting method
    always @(posedge pixelClock) begin
        // Reset sets counters to 0, starting fresh
        if (reset) begin
            hCount <= 0;
            vCount <= 0;
        end
        // Otherwise, system constantly advances
        else begin
            // When a row ends, h counter resets
            if (hCount == hRowTime) begin
                hCount <= 0;
                // When a frame ends, v counter resets, otherwise it advances
                if (vCount == vFrameTime)   vCount <= 0;
                else                        vCount <= vCount + 1;
            end
            // If we're mid-row, only hCount advances
            else begin
                hCount <= hCount + 1;
            end
        end
    end

    // syncs happen between front and back porches
    localparam hSyncStart   = DRAW_WIDTH    + hFrontTime;
    localparam hSyncEnd     = hSyncStart    + hSyncTime;

    localparam vSyncStart   = DRAW_HEIGHT   + vFrontTime;
    localparam vSyncEnd     = vSyncStart    + vSyncTime;

    always @* begin
        HSYNC = ~((hCount >= hSyncStart) && (hCount < hSyncEnd));
        VSYNC = ~((vCount >= vSyncStart) && (vCount < vSyncEnd));
    end

    /* Old FSM implementation
    // -- -- Horizontal FSM
    always @(posedge pixelClock) begin
        // Horizontal reset
        if(reset) begin
            hState          <= H0_lineStart;
            hCount          <= 1'b0;
            hBlank          <= 1'b0;
            HSYNC           <= 1'b1;
            lineComplete    <= 1'b0;
        end
        else begin
            case (hState)
                H0_lineStart: begin
                    // Counters
                    hCount <= 1'b0;
                    hBlank <= 1'b0;
                    // State
                    hState <= H1_draw;
                    // Actions
                    HSYNC <= 1'b1;
                end

                H1_draw: begin
                    // Draw until hCount is full
                    if (hCount < DRAW_WIDTH) begin
                        hState <= H1_draw;
                        hCount <= hCount + 1;
                    end
                    else begin
                        hState <= H2_front;
                        hCount <= hCount;
                    end

                    hBlank <= 1'b0;
                    // Actions
                    HSYNC <= 1'b1;
                end

                H2_front: begin
                    // Wait for front porch
                    if (hBlank < hFrontTime) begin
                        hState <= H2_front;
                        hBlank <= hBlank + 1;
                    end
                    else begin
                        hState <= H3_sync;
                        hBlank <= 1'b0;
                    end

                    hCount <= hCount;
                    // Actions
                    HSYNC <= 1'b1;
                end

                H3_sync: begin
                    // Wait for horizontal sync
                    if (hBlank < hSyncTime) begin
                        hState <= H3_sync;
                        hBlank <= hBlank + 1;
                    end
                    else begin
                        hState <= H4_back;
                        hBlank <= 1'b0;
                    end

                    hCount <= hCount;
                    // Actions
                    HSYNC <= 1'b0;    // ON
                end

                H4_back: begin
                    // Wait for back porch
                    if (hBlank < hBackTime) begin
                        hState <= H4_back;
                        hBlank <= hBlank + 1;
                    end
                    else begin
                        hState <= H0_lineStart;
                        hBlank <= 1'b0;
                        lineComplete <= 1'b1;
                    end

                    hCount <= hCount;
                    HSYNC <= 1;
                end

                default: begin
                    // Counters
                    hCount <= 1'b0;
                    hBlank <= 1'b0;
                    // State
                    hState <= H1_draw;
                    // Actions
                    HSYNC <= 1'b1;
                end
            endcase
        end
    end

    // -- -- Vertical FSM
    always @(posedge pixelClock) begin
        // Vertical reset
        if(reset) begin
            vState          <= V0_frameStart;
            vCount          <= 1'b0;
            vBlank          <= 1'b0;
            VSYNC           <= 1'b1;
        end
        else if (lineComplete) begin
            case (vState)
                V0_frameStart: begin
                    // Counters
                    vCount <= 1'b0;
                    vBlank <= 1'b0;
                    // State
                    vState <= V1_draw;
                    // Actions
                    VSYNC <= 1'b1;
                    lineComplete <= 1'b0;
                end

                V1_draw: begin
                    // Draw until vCount is full
                    if (vCount < DRAW_HEIGHT) begin
                        vState <= V1_draw;
                        vCount <= vCount + 1;
                    end
                    else begin
                        vState <= V2_front;
                        vCount <= vCount;
                    end

                    vBlank <= vBlank;
                    // Actions
                    VSYNC <= 1'b1;
                    lineComplete <= 1'b0;
                end

                V2_front: begin
                    // Wait for front porch
                    if (vBlank < vFrontTime) begin
                        vState <= V2_front;
                        vBlank <= vBlank + 1;
                    end
                    else begin
                        vState <= V3_sync;
                        vBlank <= 1'b0;
                    end

                    vCount <= vCount;
                    // Actions
                    VSYNC <= 1'b1;
                    lineComplete <= 1'b0;
                end

                V3_sync: begin
                    // Wait for vertical sync
                    if (vBlank < vSyncTime) begin
                        vState <= V3_sync;
                        vBlank <= vBlank + 1;
                    end
                    else begin
                        vState <= V4_back;
                        vBlank <= 1'b0;
                    end

                    vCount <= vCount;
                    // Actions
                    VSYNC <= 1'b0;    // ON
                    lineComplete <= 1'b0;
                end

                V4_back: begin
                    // Wait for back porch
                    if (vBlank < vBackTime) begin
                        vState <= V4_back;
                        vBlank <= vBlank + 1;
                    end
                    else begin
                        vState <= V0_frameStart;
                        vBlank <= 1'b0;
                    end

                    vCount <= vCount;
                    VSYNC <= 1'b1;
                    lineComplete <= 1'b0;
                end

                default: begin
                    // Counters
                    vCount <= 1'b0;
                    vBlank <= 1'b0;
                    // State
                    vState <= V1_draw;
                    // Actions
                    VSYNC <= 1'b1;
                    lineComplete <= 1'b0;
                end
            endcase
        end
    end*/

endmodule

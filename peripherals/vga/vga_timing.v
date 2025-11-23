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

    assign isDrawing = (hCount < DRAW_WIDTH) && (vCount < DRAW_HEIGHT);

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
endmodule

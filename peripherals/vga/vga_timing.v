/*
    Generates timing signals (horizontal and vertical sync)
    Structure:
    VFRONTPORCH
    VSYNC
    VBACKPORCH
    HFRONTPORCH | HSYNC | HBACKPORCH | DRAW
*/
module vga_timing (
    // Input:  FPGA
    input wire         clock_px, reset,
    // Output: External
    output reg         HSYNC, VSYNC,
    // Output: Internal
    output wire        isDrawing,
    output reg  [10:0] hCount, vCount,
    output reg   [3:0] rCount,
    output reg   [1:0] pCount
);
    // -- -- Display Parameters
    // 640x480
    localparam MONITOR_WIDTH        = 640;
    localparam MONITOR_HEIGHT       = 480;

    // Horizontal
    localparam hSyncTime            = 96;
    localparam hFrontTime           = 16;
    localparam hBackTime            = 48;
    localparam hRowTime             = MONITOR_WIDTH  + hFrontTime + hSyncTime + hBackTime;

    // Vertical
    localparam vSyncTime            = 2;
    localparam vFrontTime           = 10;
    localparam vBackTime            = 33;
    localparam vFrameTime           = MONITOR_HEIGHT + vFrontTime + vSyncTime + vBackTime;


    assign isDrawing =  (hCount >= hBlankTime && hCount <= hRowEnd) &&
                        (vCount >= vBlankTime && vCount <= vFrameEnd);

    // Simple counting method
    always @(posedge clock_px) begin
        // Reset sets counters to 0, starting fresh
        if (reset) begin
            hCount      <= 11'd0;
            vCount      <= 11'd0;
            pCount      <=  2'd0;
            rCount      <=  4'd0;
            wordAddr    <= 11'd0;
        end
        else begin
            if (hCount >= hRowTime) begin
                // Row end
                hCount      <= 0;
                pCount      <= 0;
                rCount      <= 0;
                if (vCount >= vFrameTime)   vCount <= 0; // Frame end
                else                        vCount <= vCount + 1;
            end
            else begin
                // Mid-row
                hCount <= hCount + 11'd1;

                if (isDrawing) begin
                    if (rCount < 9) begin
                        rCount = rCount + 1;
                    end
                    else begin
                        rCount <= 0;

                        if (pCount < 3)
                            pCount <= pCount + 1;
                        else
                            pCount <= 0;
                    end
                end
            end else begin
                // Row end
                hCount      <= 11'd0;
                pCount      <= 2'd0;
                rCount      <= 4'd0;

                if (vCount == vFrameEnd) begin
                    vCount      <= 11'd0;
                    wordAddr    <= 11'd0;
                end
                else
                    vCount <= vCount + 11'd1;
            end
        end
    end

    always @* begin
        HSYNC = ~(
            (hCount >= MONITOR_WIDTH  + hFrontTime) &&
            (hCount <  MONITOR_WIDTH  + hFrontTime + hSyncTime));
        VSYNC = ~(
            (vCount >= MONITOR_HEIGHT + vFrontTime) &&
            (vCount <  MONITOR_HEIGHT + vFrontTime + vSyncTime));
    end
endmodule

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
    assign isDrawing = (hState == H1_draw) && (vState == V1_draw);

    reg [7:0] hBlank; // Horizontal blanking is 0-279, needs 8 bits to fit
    reg [5:0] vBlank; // Vertical blanking is 0-44, needs 6 bits to fit

    // Infinite parameters ahead
    localparam HI = 1;
    localparam LO = 0;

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
    localparam MONITOR_WIDTH        = 1920;
    localparam MONITOR_HEIGHT       = 1080;

    localparam DRAW_WIDTH           = MONITOR_WIDTH - 1;
    localparam DRAW_HEIGHT          = MONITOR_HEIGHT - 1;

    // Horizontal
    localparam hSyncTime            = 44;
    localparam hFrontTime           = 88;
    localparam hBackTime            = 148;
    // Vertical
    localparam vSyncTime            = 5;
    localparam vFrontTime           = 4;
    localparam vBackTime            = 36;

    /*
     -- -- FSM
    */
    always @(posedge pixelClock) begin
        // Reset button draws a new frame
        if(reset) begin
            // Horizontal reset
            hState          <= H0_lineStart;
            hCount          <= 0;
            hBlank          <= 0;
            HSYNC           <= HI;
            lineComplete    <= LO;

            // Vertical reset
            vState          <= V0_frameStart;
            vCount          <= 0;
            vBlank          <= 0;
            VSYNC           <= HI;
        end
        else begin
            case (hState)
                H0_lineStart: begin
                    // Counters
                    hCount <= 0;
                    hBlank <= 0;
                    // State
                    hState <= H1_draw;
                    // Actions
                    lineComplete <= LO;
                    HSYNC <= HI;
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

                    hBlank <= hBlank;
                    // Actions
                    lineComplete <= LO;
                    HSYNC <= HI;
                end

                H2_front: begin
                    // Wait for front porch
                    if (hBlank < hFrontTime) begin
                        hState <= H2_front;
                        hBlank <= hBlank + 1;
                    end
                    else begin
                        hState <= H3_sync;
                        hBlank <= 0;
                    end

                    hCount <= hCount;
                    // Actions
                    lineComplete <= LO;
                    HSYNC <= HI;
                end

                H3_sync: begin
                    // Wait for horizontal sync
                    if (hBlank < hSyncTime) begin
                        hState <= H3_sync;
                        hBlank <= hBlank + 1;
                    end
                    else begin
                        hState <= H4_back;
                        hBlank <= 0;
                    end

                    hCount <= hCount;
                    // Actions
                    lineComplete <= LO;
                    HSYNC <= LO;    // ON
                end

                H4_back: begin
                    // Wait for back porch
                    if (hBlank < hBackTime) begin
                        hState <= H4_back;
                        hBlank <= hBlank + 1;
                    end
                    else begin
                        hState <= H0_lineStart;
                        hBlank <= 0;
                        lineComplete <= HI;
                    end

                    hCount <= hCount;
                    HSYNC <= HI;
                end

                default: begin
                    // Counters
                    hCount <= 0;
                    hBlank <= 0;
                    // State
                    hState <= H1_draw;
                    // Actions
                    lineComplete <= LO;
                    HSYNC <= HI;
                end
            endcase

            if (lineComplete) begin
                case (vState)
                    V0_frameStart: begin
                        // Counters
                        vCount <= 0;
                        vBlank <= 0;
                        // State
                        vState <= V1_draw;
                        // Actions
                        VSYNC <= HI;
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
                        VSYNC <= HI;
                    end

                    V2_front: begin
                        // Wait for front porch
                        if (vBlank < vFrontTime) begin
                            vState <= V2_front;
                            vBlank <= vBlank + 1;
                        end
                        else begin
                            vState <= V3_sync;
                            vBlank <= 0;
                        end

                        vCount <= vCount;
                        // Actions
                        VSYNC <= HI;
                    end

                    V3_sync: begin
                        // Wait for vertical sync
                        if (vBlank < vSyncTime) begin
                            vState <= V3_sync;
                            vBlank <= vBlank + 1;
                        end
                        else begin
                            vState <= V4_back;
                            vBlank <= 0;
                        end

                        vCount <= vCount;
                        // Actions
                        VSYNC <= LO;    // ON
                    end

                    V4_back: begin
                        // Wait for back porch
                        if (vBlank < vBackTime) begin
                            vState <= V4_back;
                            vBlank <= vBlank + 1;
                        end
                        else begin
                            vState <= V0_frameStart;
                            vBlank <= 0;
                        end

                        vCount <= vCount;
                        VSYNC <= HI;
                    end

                    default: begin
                        // Counters
                        vCount <= 0;
                        vBlank <= 0;
                        // State
                        vState <= V1_draw;
                        // Actions
                        VSYNC <= HI;
                    end
                endcase
            end
        end
    end

endmodule

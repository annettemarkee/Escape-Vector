/*
    Accesses memory for pixel color data.
*/
module vga_memaccess (
    // Input:  FPGA
    input             clock_px, reset,
    // Input:  Internal
    input wire        isDrawing,
    input wire [10:0] hCount, vCount,
    input      [15:0] data_out_b,
    // Output: Internal
    output reg [15:0] addr_b,
    output reg [3:0]  colorCode,
    output reg        vga_req
);
    localparam BUFFER_START     = 0; // 16'hA200;    // 0 for test purposes

    // -- -- Local Variables
    wire  [9:0] xRender = (hCount / 10);    // 0-63 plus blanking
    wire  [9:0] yRender = (vCount / 10);    // 0-47 plus blanking
    wire [12:0] xyRender = xRender + (64 * yRender); // current pixel position

    wire  [1:0] pixelIndex = (xRender + 1) % 4;   // current pixel 0 1 2 3 in a given word

    wire [15:0] wordIndex = xyRender[12:2]; // current word 0-15 in a row
    reg  [15:0] wordCurrent;
    reg  [15:0] wordBuffer;
    reg  [15:0] wordBuffer2;

    always @(posedge clock_px) begin
        wordBuffer2 <= data_out_b;
    end

    reg haveWePulled;
    reg [3:0] finalPixel;

    // -- -- Clock Logic
    always @(posedge clock_px) begin
        if (reset) begin
            // Internal storage
            wordCurrent                 <= 16'd0;
            wordBuffer                  <= 0;
            haveWePulled                <= 0;
            finalPixel <= 0;
            // Memory access
            addr_b                      <= BUFFER_START;
            vga_req                     <= 1'b0;
            // Output blank
            colorCode                   <= 4'b0000;
        end else begin
            if (isDrawing) begin
                case (pixelIndex)
                    0: begin
                        colorCode       <= wordCurrent[15:12];
                        addr_b          <= BUFFER_START + wordIndex + 1;
                        vga_req         <= 1;
                        haveWePulled    <= 0;
                    end
                    1: begin
                        colorCode       <= wordCurrent[11:8];
                        if (!haveWePulled) begin
                            wordBuffer      <= wordBuffer2;
                            haveWePulled    <= 1;
                        end
                        vga_req         <= 0;
                        finalPixel <= wordCurrent[3:0];
                    end
                    2: begin
                        colorCode       <= wordCurrent[7:4];
                    end
                    3: begin
                        colorCode       <= finalPixel;
                        wordCurrent <= wordBuffer;
                    end
                    default: begin
                        colorCode       <= 4'b0000;
                        addr_b          <= BUFFER_START + wordIndex;
                        wordCurrent     <= data_out_b;
                    end
                endcase
            end else begin
                // Blanking state
                colorCode               <= 4'b0000;
                vga_req                 <= 0;
            end
        end
    end
endmodule

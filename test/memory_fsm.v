/*
Instantiated by memory_test.v to test memory for Lab 3.
Performs the following on memory:
Write-Read-Modify-Write-Read-Verify
*/
module memory_fsm (
    clock,
    reset,
    data_out_a,
    data_out_b,
    data_in_a,
    data_in_b,
    addr_a,
    addr_b,
    write_enable_a,
    write_enable_b,

    display_a,
    display_b,

    state,
    block_index
);
    // Declarations: Parameters, Inputs, Outputs, Locals
        // Parameters: State IDs
            parameter S00_WRITE     = 4'b0000;
            parameter S01_READ      = 4'b0001;
            parameter S02_MODIFY    = 4'b0010;
            parameter S03_READ      = 4'b0011;
            parameter S04_WRITE     = 4'b0100;
            parameter S05_READ      = 4'b0101;
            parameter S06_MODIFY    = 4'b0110;
            parameter S07_READ      = 4'b0111;

        // Inputs: Buttons, RAM Data Outputs
            input wire clock;
            input wire reset;
            input wire [15:0]data_out_a;
            input wire [15:0]data_out_b;
        // Outputs: RAM Inputs, 7Seg Displays
            // RAM Inputs
            output reg [15:0] data_in_a, data_in_b;
            output reg [15:0] addr_a, addr_b;
            output reg write_enable_a, write_enable_b;
            // 7Seg Displays
            output wire [15:0] display_a, display_b;
            output reg [3:0] state_a, state_b;

        // Output and local var
            output reg [3:0] state;
            output reg [6:0] block_index;

        // Calculate index
        wire [15:0] block_start;
        assign block_start = 512 * block_index;

    // State Cycling
    always @(posedge clock or posedge reset) begin
        if (reset) begin
            state = 0;
        end else begin
            case (state)
                S00_WRITE:  state <= S01_READ;
                S01_READ:   state <= S02_MODIFY;
                S02_MODIFY: state <= S03_READ;
                S03_READ:   state <= S04_WRITE;
                S04_WRITE:  state <= S05_READ;
                S05_READ:   state <= S06_MODIFY;
                S06_MODIFY: state <= S07_READ;
                S07_READ:   state <= S00_WRITE;
                default:    state <= S00_WRITE;
            endcase
        end
    end

    // Always display the value in memory, continously not on edge
    assign display_a = data_out_a;
    assign display_b = data_out_b;

    // State Logic
        /* Always update all outputs to prevent latches:
            // RAM Inputs
            output reg [15:0] data_in_a, data_in_b;
            output reg [15:0] addr_a, addr_b;
            output reg write_enable_a, write_enable_b;
            // 7Seg Displays
            output reg [15:0] display_a, display_b;
            output reg [4:0] state_a, state_b;
        */
    always @(state) begin
        // Display our state
        state_a = state;
        state_b = state;
        case (state)
            S00_WRITE: begin
                // Expected: [bindex] [random] [random]

                // Write 01 to block(0) via A
                write_enable_a = 1;
                addr_a = block_index;
                data_in_a = 'd1;

                // Write 02 to block(1) via B
                write_enable_b = 1;
                addr_b = block_index + 1;
                data_in_b = 'd2;
            end

            S01_READ: begin
                // Expected: [bindex] 01 02

                // Read from block(0) via A
                write_enable_a = 0;
                addr_a = block_index;

                // Read from block(1) via B
                write_enable_b = 0;
                addr_b = block_index + 1;

                // dont care
                data_in_a = 0;
                data_in_b = 0;
            end

            S02_MODIFY: begin
                // Expected: [bindex] 02 01  (switched ports)

                // Write 03 to block(1) via A
                write_enable_a = 1;
                addr_a = block_index + 1;
                data_in_a = 'd3;

                // Write 04 to block(0) via B
                write_enable_b = 1;
                addr_b = block_index;
                data_in_b = 'd4;
            end

            S03_READ: begin
                // Expected: [bindex] 03 04

                // Read from block(1) via A
                write_enable_a = 0;
                addr_a = block_index + 1;

                // Read from block(0) via B
                write_enable_b = 0;
                addr_b = block_index;

                // dont care
                data_in_a = 0;
                data_in_b = 0;
            end

            S04_WRITE: begin
                // Expected: [bindex] [random] [random]

                // Write 05 to block(510) via A
                write_enable_a = 1;
                addr_a = block_index + 510;
                data_in_a = 'd5;

                // Write 06 to block(511) via B
                write_enable_b = 1;
                addr_b = block_index + 511;
                data_in_b = 'd6;
            end

            S05_READ: begin
                // Expected: [bindex] 05 06

                // Read from block(510) via A
                write_enable_a = 0;
                addr_a = block_index + 510;

                // Read from block(511) via B
                write_enable_b = 0;
                addr_b = block_index + 511;

                // dont care
                data_in_a = 0;
                data_in_b = 0;
            end

            S06_MODIFY: begin
                // Expected: [bindex] 06 05  (switched ports)

                // Write 07 to block(511) via A
                write_enable_a = 1;
                addr_a = block_index + 511;
                data_in_a = 'd7;

                // Write 08 to block(510) via B
                write_enable_b = 1;
                addr_b = block_index + 510;
                data_in_b = 'd8;
            end

            S07_READ: begin
                // Expected: [bindex] 07 08

                // Read from block(511) via A
                write_enable_a = 0;
                addr_a = block_index + 1;

                // Read from block(510) via B
                write_enable_b = 0;
                addr_b = block_index;

                // dont care
                data_in_a = 0;
                data_in_b = 0;

            end

            default: begin
                write_enable_a = 0;
                write_enable_b = 0;
                addr_a = 0;
                addr_b = 0;
                data_in_a = 0;
                data_in_b = 0;
            end
        endcase
    end
endmodule

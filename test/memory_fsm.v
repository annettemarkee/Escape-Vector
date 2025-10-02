/*
Instantiated by memory_test.v to test memory for Lab 3.
Performs the following on memory:
Write-Read-Modify-Write-Read-Verify
*/
module memory_fsm (
    clock,
    reset,
    increment_block_index,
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
            // First 4 operate on lower side of a block,
            // Last 4 operate on upper side of a block
            parameter S0_LOWER_WRITE     = 4'b0000;
            parameter S1_LOWER_READ      = 4'b0001;
            parameter S2_LOWER_MODIFY    = 4'b0010;
            parameter S3_LOWER_READ      = 4'b0011;
            parameter S4_UPPER_WRITE     = 4'b0100;
            parameter S5_UPPER_READ      = 4'b0101;
            parameter S6_UPPER_MODIFY    = 4'b0110;
            parameter S7_UPPER_READ      = 4'b0111;

        // Inputs: Buttons, RAM Data Outputs input wire clock;
            input wire clock;
            input wire reset;
            input wire increment_block_index;
            input wire [15:0]data_out_a;
            input wire [15:0]data_out_b;

        // Outputs: RAM Inputs, 7Seg Displays, Current State and Block
            // RAM Inputs
            output reg [15:0] data_in_a, data_in_b;
            output reg [15:0] addr_a, addr_b;
            output reg write_enable_a, write_enable_b;
            // 7Seg Displays
            output wire [15:0] display_a, display_b;
            // Current State and Block
            output reg [3:0] state;
            output reg [6:0] block_index;

        // Calculate index
        wire [15:0] block_start;
        assign block_start = (512 * block_index);

    // State Cycling
    always @(posedge clock or posedge reset or posedge increment_block_index) begin
        if (reset) begin
            state <= 0;
				block_index <= 0;

        end else if (increment_block_index) begin
            state <= 0;
            block_index <= block_index + 1;

        end else begin
            case (state)
                S0_LOWER_WRITE:  state <= S1_LOWER_READ;
                S1_LOWER_READ:   state <= S2_LOWER_MODIFY;
                S2_LOWER_MODIFY: state <= S3_LOWER_READ;
                S3_LOWER_READ:   state <= S4_UPPER_WRITE;
                S4_UPPER_WRITE:  state <= S5_UPPER_READ;
                S5_UPPER_READ:   state <= S6_UPPER_MODIFY;
                S6_UPPER_MODIFY: state <= S7_UPPER_READ;
                S7_UPPER_READ:   state <= S0_LOWER_WRITE;
                default:    state <= S0_LOWER_WRITE;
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
        */
    always @(state) begin
        case (state)
            S0_LOWER_WRITE: begin
                // Expected: [bindex] [random] [random]

                // Write 01 to block(0) via A
                write_enable_a = 1;
                addr_a = block_start;
                data_in_a = 'd1;

                // Write 02 to block(1) via B
                write_enable_b = 1;
                addr_b = block_start + 1;
                data_in_b = 'd2;
            end

            S1_LOWER_READ: begin
                // Expected: [bindex] 01 02

                // Read from block(0) via A
                write_enable_a = 0;
                addr_a = block_start;

                // Read from block(1) via B
                write_enable_b = 0;
                addr_b = block_start + 1;

                // dont care
                data_in_a = 0;
                data_in_b = 0;
            end

            S2_LOWER_MODIFY: begin
                // Expected: [bindex] 02 01  (switched ports)

                // Write 03 to block(1) via A
                write_enable_a = 1;
                addr_a = block_start + 1;
                data_in_a = 'd3;

                // Write 04 to block(0) via B
                write_enable_b = 1;
                addr_b = block_start;
                data_in_b = 'd4;
            end

            S3_LOWER_READ: begin
                // Expected: [bindex] 03 04

                // Read from block(1) via A
                write_enable_a = 0;
                addr_a = block_start + 1;

                // Read from block(0) via B
                write_enable_b = 0;
                addr_b = block_start;

                // dont care
                data_in_a = 0;
                data_in_b = 0;
            end

            S4_UPPER_WRITE: begin
                // Expected: [bindex] [random] [random]

                // Write 05 to block(510) via A
                write_enable_a = 1;
                addr_a = block_start + 510;
                data_in_a = 'd5;

                // Write 06 to block(511) via B
                write_enable_b = 1;
                addr_b = block_start + 511;
                data_in_b = 'd6;
            end

            S5_UPPER_READ: begin
                // Expected: [bindex] 05 06

                // Read from block(510) via A
                write_enable_a = 0;
                addr_a = block_start + 510;

                // Read from block(511) via B
                write_enable_b = 0;
                addr_b = block_start + 511;

                // dont care
                data_in_a = 0;
                data_in_b = 0;
            end

            S6_UPPER_MODIFY: begin
                // Expected: [bindex] 06 05  (switched ports)

                // Write 07 to block(511) via A
                write_enable_a = 1;
                addr_a = block_start + 511;
                data_in_a = 'd7;

                // Write 08 to block(510) via B
                write_enable_b = 1;
                addr_b = block_start + 510;
                data_in_b = 'd8;
            end

            S7_UPPER_READ: begin
                // Expected: [bindex] 07 08

                // Read from block(511) via A
                write_enable_a = 0;
                addr_a = block_start + 1;

                // Read from block(510) via B
                write_enable_b = 0;
                addr_b = block_start;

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

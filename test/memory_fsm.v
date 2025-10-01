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
    state_a,
    state_b
);
    // Declarations: Parameters, Inputs, Outputs, Locals
        // Parameters: State IDs
            parameter S0_WRITE     = 4'b0000;
            parameter S1_READ      = 4'b0001;
            parameter S2_MODIFY_AND_WRITE    = 4'b0010;
            parameter S3_READ      = 4'b0011;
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
        // Locals: FSM State, local copies of values for modification
            reg [3:0] state;

    // State Cycling
    always @(posedge clock or posedge reset) begin
        if (reset) begin
            state = 0;
        end else begin
            case (state)
                S0_WRITE:   state <= S1_READ;
                S1_READ:    state <= S2_MODIFY_AND_WRITE;
                S2_MODIFY_AND_WRITE:   state <= S3_READ;
                S3_READ:    state <= S0_WRITE; // Loop back to state 0
                // TODO: S4-S7 for looking at mem block 2
                default:    state <= S0_WRITE;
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
            S0_WRITE: begin
                // Expected: [random] 00 [random]

                // Write 02 to memory 200 through A
                write_enable_a = 1;
                data_in_a = 2;
                addr_a = 200;

                // Write 44 to memory 60 through B
                write_enable_b = 1;
                data_in_b = 44;
                addr_b = 60;

            end

            S1_READ: begin
                // Expected: 44 11 02, we're switching ports

                // Read from memory 60 through A
                write_enable_a = 0;
                addr_a = 60;

                // Read from memory 200 through B
                write_enable_b = 0;
                addr_b = 200;

                // Unused mem control signals
                data_in_a = 0;
                data_in_b = 0;

            end

            // We're not doing a write using the value returned from the old read,
            // because verilog hates us
            S2_MODIFY_AND_WRITE: begin
                // Expected: 22 33 14

                // Read from 60, add 2
                write_enable_a = 1;
                addr_a = 60;
                data_in_a = data_out_a + 2;

                // Read from 200, divide by 2
                write_enable_b = 1;
                addr_b = 200;
                data_in_b = data_out_b / 2;
            end

            S3_READ: begin
                // Expected: 14 44 22, swap ports once more

                // Read from memory 200 through A
                write_enable_a = 0;
                addr_a = 200;

                // Read from memory 60 through B
                write_enable_b = 0;
                addr_b = 60;

                // Unused outputs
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

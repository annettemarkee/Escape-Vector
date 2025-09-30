/*
Instantiated by memory_test.v to test memory for Lab 3.
Performs the following on memory:
Write-Read-Modify-Write-Read-Verify
*/
module memory_fsm (
    clock,
    reset,
    d_out_a,
    d_out_b,
    data_a,
    data_b,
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
            parameter S2_MODIFY    = 4'b0010;
            parameter S3_WRITE     = 4'b0011;
            parameter S4_READ      = 4'b0100;
        // Inputs: Buttons, RAM Data Outputs
            input wire clock;
            input wire reset;
            input wire d_out_a;
            input wire d_out_b;
        // Outputs: RAM Inputs, 7Seg Displays
            // RAM Inputs
            output reg [15:0] data_a, data_b;
            output reg [15:0] addr_a, addr_b;
            output reg write_enable_a, write_enable_b;
            // 7Seg Displays
            output reg [15:0] display_a, display_b;
            output reg [4:0] state_a, state_b;
        // Locals: FSM State, local copies of values for modification
            reg [3:0] state;
            reg [15:0] local_a, local_b;

    // State Cycling
    always @(posedge clock or posedge reset) begin
        if (reset) begin
            state = 0;
        end else begin
            case (state)
                S0_WRITE:   state <= S1_READ;
                S1_READ:    state <= S2_MODIFY;
                S2_MODIFY:  state <= S3_WRITE;
                S3_WRITE:   state <= S4_READ;
                S4_READ:    state <= S0_WRITE; // Loop back to state 0
                default:    state <= S0_WRITE;
            endcase
        end
    end

    // State Logic
        /* Always update all outputs to prevent latches:
            // RAM Inputs
            output reg [15:0] data_a, data_b;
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
        // Display our local values
            // TODO: Is this okay to declare before locals are assigned?
            // TODO: Will locals even be properly preserved between states?
        display_a = local_a;
        display_b = local_b;
        case (state)
            S0_WRITE: begin
                // Expected: 02 00 44
                local_a = 2;
                local_b = 44;
                // Write 02 to memory 200 through A
                write_enable_a = 1;
                data_a = local_a;
                addr_a = 200;
                // Write 44 to memory 60 through B
                write_enable_b = 1;
                data_b = local_b;
                addr_b = 60;
            end
            S1_READ: begin
                // Expected: 44 11 02, we're switching ports
                // Read from memory 60 through A
                write_enable_a = 0;
                addr_a = 60;
                local_a = d_out_a;
                // Read from memory 200 through B
                write_enable_b = 0;
                addr_b = 200;
                local_b = d_out_b;
                // Unused outputs
                data_a = 0;
                data_b = 0;
            end
            S2_MODIFY: begin
                // Expected: 22 22 14
                // Divide value read from memory 60 by 2
                local_a = local_a + 20;
                // Add 12 to value read from memory 200 
                local_b = local_b + 12;
                // Unused outputs
                write_enable_a = 0;
                write_enable_b = 0;
                addr_a = 0;
                addr_b = 0;
                data_a = 0;
                data_b = 0;
            end
            S3_WRITE: begin  
                // Expected: 22 33 14
                // Write newly divded value back to memory 60
                write_enable_a = 1;
                addr_a = 60;
                data_a = local_a;
                // Write newly added value back to memory 200
                write_enable_b = 1;
                addr_b = 200;
                data_b = local_b;
            end
            S4_READ: begin
                // Expected: 14 44 22, swap ports once more
                // Read from memory 200 through A
                write_enable_a = 0;
                addr_a = 200;
                local_a = d_out_a;
                // Read from memory 60 through B
                write_enable_b = 0;
                addr_b = 60;
                local_b = d_out_b;
                // Unused outputs
                data_a = 0;
                data_b = 0;
            end
            default: begin
                write_enable_a = 0;
                write_enable_b = 0;
                addr_a = 0;
                addr_b = 0;
                data_a = 0;
                data_b = 0;
            end
        endcase
    end
endmodule

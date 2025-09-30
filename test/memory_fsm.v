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
        // Parameters: States, State Displays
            parameter S0_WRITE     = 4'b0000;
            parameter S1_READ      = 4'b0001;
            parameter S2_MODIFY    = 4'b0010;
            parameter S3_WRITE     = 4'b0011;
            parameter S4_READ      = 4'b0100;
        // Inputs: Clock, Reset, RAM Data Outputs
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
        case (state)
            S0_WRITE: begin  // Write
            /*
                flags_write_enable = 0;
                regEnable = 'b0000000000000001;
                opcode = 'b000000000000;
                muxAsel = 'b0000;
                muxBsel = 'b0000;
                regloadEnable = 1;
                regload = 'b0000000000000001;
                readout_reg_selector = 'b0001;
            */
                // Write 02 to A, 44 to B
            /*
            data_a = 
            data_b =
            addr_a =
            addr_b =
            write_enable_a =
            write_enable_b =
            display_a =
            display_b =
            state_a =
            state_b =
            */
            
            end
            S1_READ: begin  // Read
                flags_write_enable = 0;
                regEnable = 'b0000000000000010;
                opcode = 'b000000000000;
                muxAsel = 'b0000;
                muxBsel = 'b0000;
                regloadEnable = 1;
                regload = 'b0000000000000001;
                readout_reg_selector = 'b0000;

            end
            S2_MODIFY: begin  // Modify
                flags_write_enable = 1;
                regEnable = 'b0000000000000001;  // r0
                opcode = OP_ADD;
                muxAsel = 'b0000;  // reg 0
                muxBsel = 'b0001;  // reg 1
                regloadEnable = 0;
                regload = 'b0000000000000000;
                readout_reg_selector = 'b0001;

            end
            S3_WRITE: begin  // add r0 and r1, load into r1                      // 2
                flags_write_enable = 1;
                regEnable = 'b0000000000000010;  // r1
                opcode = OP_ADD;
                muxAsel = 'b0000;  // reg 0
                muxBsel = 'b0001;  // reg 1
                regloadEnable = 0;
                regload = 'b0000000000000000;
                readout_reg_selector = 'b0000;

            end
            S4_READ: begin
                // do stuff
            end
            default: begin
                flags_write_enable = 0;
                regEnable = 'b0000000000000000;
                opcode = 'b000000000000;
                muxAsel = 'b0000;
                muxBsel = 'b0000;
                regloadEnable = 0;
                regload = 'b0000000000000000;
                readout_reg_selector = 'b0000;
            end
        endcase
    end
endmodule

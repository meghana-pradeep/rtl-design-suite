//=============================================================================
// seq_detector_mealy.v -- Mealy FSM sequence detector for "1011"
//
// Author : Meghana Pradeep
// Description:
//   Overlapping Mealy machine for the same pattern as seq_detector_moore.
//   The output depends on BOTH the current state and the current input,
//   so `detected` goes high combinationally in the same cycle in which the
//   final '1' is presented on `din` -- one cycle earlier than the Moore
//   version, and it follows `din` if `din` changes mid-cycle.
//
//   Only four states are needed (no dedicated "detected" state), because
//   detection is signalled on the S3 --1--> S1 transition:
//     S0: ""     S1: "1"    S2: "10"    S3: "101"
//
//   Transition table (state, din -> next state, detected):
//     S0: 0->S0,0   1->S1,0
//     S1: 0->S2,0   1->S1,0     ("11" still ends in prefix "1")
//     S2: 0->S0,0   1->S3,0
//     S3: 0->S2,0   1->S1,1     ("1010"->"10"; "1011" detected, and the
//                                 trailing "1" is kept for overlap)
//   Reset is synchronous and active high.
//=============================================================================
`timescale 1ns/1ps

module seq_detector_mealy (
    input  wire clk,
    input  wire rst,       // synchronous, active high
    input  wire din,
    output wire detected
);

    localparam S0 = 2'd0;
    localparam S1 = 2'd1;
    localparam S2 = 2'd2;
    localparam S3 = 2'd3;

    reg [1:0] state;
    reg [1:0] next_state;

    // State register
    always @(posedge clk) begin
        if (rst)
            state <= S0;
        else
            state <= next_state;
    end

    // Next-state logic
    always @* begin
        case (state)
            S0:      next_state = din ? S1 : S0;
            S1:      next_state = din ? S1 : S2;
            S2:      next_state = din ? S3 : S0;
            S3:      next_state = din ? S1 : S2;
            default: next_state = S0;
        endcase
    end

    // Mealy output: function of state AND input.
    assign detected = (state == S3) && din;

endmodule

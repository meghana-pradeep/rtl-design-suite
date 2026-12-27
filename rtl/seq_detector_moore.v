//=============================================================================
// seq_detector_moore.v -- Moore FSM sequence detector for "1011"
//
// Author : Meghana Pradeep
// Description:
//   Overlapping Moore machine. The output depends only on the current
//   state, so `detected` goes high for exactly one full clock cycle AFTER
//   the clock edge that samples the final '1' of the pattern.
//
//   States record the longest suffix of the input stream seen so far that
//   is also a prefix of "1011":
//     S0: ""     S1: "1"    S2: "10"    S3: "101"    S4: "1011" (detected)
//
//   Transition table (state, din -> next state):
//     S0: 0->S0, 1->S1
//     S1: 0->S2, 1->S1        ("11" still ends in prefix "1")
//     S2: 0->S0, 1->S3
//     S3: 0->S2, 1->S4        ("1010" ends in prefix "10")
//     S4: 0->S2, 1->S1        (overlap: "10110"->"10", "10111"->"1")
//
//   Because S4 transitions keep the overlapping suffix, patterns that share
//   bits are both reported, e.g. 1011011 contains "1011" twice.
//   Reset is synchronous and active high.
//=============================================================================
`timescale 1ns/1ps

module seq_detector_moore (
    input  wire clk,
    input  wire rst,       // synchronous, active high
    input  wire din,
    output wire detected
);

    localparam S0 = 3'd0;
    localparam S1 = 3'd1;
    localparam S2 = 3'd2;
    localparam S3 = 3'd3;
    localparam S4 = 3'd4;

    reg [2:0] state;
    reg [2:0] next_state;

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
            S3:      next_state = din ? S4 : S2;
            S4:      next_state = din ? S1 : S2;
            default: next_state = S0;
        endcase
    end

    // Moore output: function of state only.
    assign detected = (state == S4);

endmodule

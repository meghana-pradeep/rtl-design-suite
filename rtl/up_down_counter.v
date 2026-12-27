//=============================================================================
// up_down_counter.v -- Parameterized up/down counter
//
// Author : Meghana Pradeep
// Description:
//   Synthesizable binary counter with synchronous active-high reset,
//   parallel load and enable. Priority on each rising clock edge:
//       rst  >  load  >  enable (count)  >  hold
//   The count wraps around at both ends (all-ones -> 0 counting up,
//   0 -> all-ones counting down).
//
//   terminal_count is combinational: it is high while the counter sits at
//   the end of its range in the selected direction (all-ones when counting
//   up, zero when counting down). It can be used to cascade counters or to
//   generate a rollover pulse in surrounding logic.
//=============================================================================
`timescale 1ns/1ps

module up_down_counter #(
    parameter WIDTH = 8
) (
    input  wire             clk,
    input  wire             rst,        // synchronous, active high
    input  wire             en,
    input  wire             load,
    input  wire             up_down,    // 1 = count up, 0 = count down
    input  wire [WIDTH-1:0] data_in,
    output reg  [WIDTH-1:0] count,
    output wire             terminal_count
);

    assign terminal_count = up_down ? (count == {WIDTH{1'b1}})
                                    : (count == {WIDTH{1'b0}});

    always @(posedge clk) begin
        if (rst)
            count <= {WIDTH{1'b0}};
        else if (load)
            count <= data_in;
        else if (en)
            count <= up_down ? (count + 1'b1) : (count - 1'b1);
        // else: hold
    end

endmodule

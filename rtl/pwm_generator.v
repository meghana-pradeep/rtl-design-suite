//=============================================================================
// pwm_generator.v -- Parameterized PWM generator (bonus module)
//
// Author : Meghana Pradeep
// Description:
//   A free-running counter cycles through 0 .. period-1 and the output is
//   high while count < duty, giving a duty cycle of duty/period. With
//   period = 100 and duty = 25 the output is high 25% of the time.
//   Setting duty = 0 gives a constant 0 and duty >= period a constant 1.
//   A period of 0 disables the output (pwm held at 0, counter held at 0).
//   `en` freezes both the counter and the output when low.
//   Reset is synchronous and active high.
//
//   Changing period/duty mid-cycle takes effect immediately on the
//   comparison; for glitch-free updates in a larger design, register new
//   values at the period boundary (count == 0) in the surrounding logic.
//=============================================================================
`timescale 1ns/1ps

module pwm_generator #(
    parameter WIDTH = 8
) (
    input  wire             clk,
    input  wire             rst,     // synchronous, active high
    input  wire             en,
    input  wire [WIDTH-1:0] period,  // counts per PWM cycle
    input  wire [WIDTH-1:0] duty,    // counts high per cycle
    output wire             pwm
);

    reg [WIDTH-1:0] count;

    always @(posedge clk) begin
        if (rst)
            count <= {WIDTH{1'b0}};
        else if (en) begin
            if ((period == {WIDTH{1'b0}}) || (count >= period - 1'b1))
                count <= {WIDTH{1'b0}};
            else
                count <= count + 1'b1;
        end
        // else: hold
    end

    assign pwm = (period != {WIDTH{1'b0}}) && (count < duty);

endmodule

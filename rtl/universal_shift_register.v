//=============================================================================
// universal_shift_register.v -- Parameterized universal shift register
//
// Author : Meghana Pradeep
// Description:
//   One register that covers the classic shift-register configurations,
//   selected by `mode` (sampled on the rising clock edge):
//
//     mode = 2'b00 : hold            (no change)
//     mode = 2'b01 : shift right     serial_in_r enters at the MSB
//     mode = 2'b10 : shift left      serial_in_l enters at the LSB
//     mode = 2'b11 : parallel load   q <= data_in
//
//   How the classic configurations map onto it:
//     SISO : shift mode + read the bit leaving the far end
//            (serial_out_l when shifting right, serial_out_r when
//             shifting left)
//     SIPO : shift mode + read the parallel output q
//     PISO : parallel load, then shift and read the serial output
//     PIPO : parallel load + read q
//
//   Reset is synchronous and active high and has priority over `mode`.
//=============================================================================
`timescale 1ns/1ps

module universal_shift_register #(
    parameter WIDTH = 8
) (
    input  wire             clk,
    input  wire             rst,          // synchronous, active high
    input  wire [1:0]       mode,
    input  wire             serial_in_r,  // enters MSB on shift right
    input  wire             serial_in_l,  // enters LSB on shift left
    input  wire [WIDTH-1:0] data_in,
    output reg  [WIDTH-1:0] q,
    output wire             serial_out_r, // MSB (bit leaving on shift left)
    output wire             serial_out_l  // LSB (bit leaving on shift right)
);

    localparam MODE_HOLD  = 2'b00;
    localparam MODE_RIGHT = 2'b01;
    localparam MODE_LEFT  = 2'b10;
    localparam MODE_LOAD  = 2'b11;

    assign serial_out_r = q[WIDTH-1];
    assign serial_out_l = q[0];

    always @(posedge clk) begin
        if (rst) begin
            q <= {WIDTH{1'b0}};
        end else begin
            case (mode)
                MODE_HOLD:  q <= q;
                MODE_RIGHT: q <= {serial_in_r, q[WIDTH-1:1]};
                MODE_LEFT:  q <= {q[WIDTH-2:0], serial_in_l};
                MODE_LOAD:  q <= data_in;
                default:    q <= q;
            endcase
        end
    end

endmodule

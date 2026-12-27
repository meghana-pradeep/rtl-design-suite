//=============================================================================
// alu.v -- Parameterized combinational ALU
//
// Author : Meghana Pradeep
// Description:
//   Synthesizable, purely combinational ALU. Shift operations shift operand
//   A by one bit position (logical shifts). The SLT operation performs a
//   signed less-than comparison.
//
// Opcode map (opcode[3:0]):
//   4'b0000 ADD   result = A + B
//   4'b0001 SUB   result = A - B
//   4'b0010 AND   result = A & B
//   4'b0011 OR    result = A | B
//   4'b0100 XOR   result = A ^ B
//   4'b0101 NOT   result = ~A          (B ignored)
//   4'b0110 SHL   result = A << 1      (logical)
//   4'b0111 SHR   result = A >> 1      (logical)
//   4'b1000 SLT   result = (A < B) signed ? 1 : 0
//   others        result = 0
//
// Flags:
//   zero     : result == 0
//   negative : result[WIDTH-1] (sign bit of result)
//   carry    : ADD -> carry-out; SUB -> 1 when no borrow (A >= B unsigned);
//              SHL -> bit shifted out (old A[WIDTH-1]);
//              SHR -> bit shifted out (old A[0]); 0 for all other ops.
//   overflow : signed overflow, meaningful for ADD and SUB only (else 0).
//   eq/gt/lt : unsigned comparison of A and B, valid for every opcode.
//=============================================================================
`timescale 1ns/1ps

module alu #(
    parameter WIDTH = 8
) (
    input  wire [WIDTH-1:0] a,
    input  wire [WIDTH-1:0] b,
    input  wire [3:0]       opcode,
    output reg  [WIDTH-1:0] result,
    output wire             zero,
    output wire             negative,
    output reg              carry,
    output reg              overflow,
    output wire             eq,
    output wire             gt,
    output wire             lt
);

    localparam OP_ADD = 4'b0000;
    localparam OP_SUB = 4'b0001;
    localparam OP_AND = 4'b0010;
    localparam OP_OR  = 4'b0011;
    localparam OP_XOR = 4'b0100;
    localparam OP_NOT = 4'b0101;
    localparam OP_SHL = 4'b0110;
    localparam OP_SHR = 4'b0111;
    localparam OP_SLT = 4'b1000;

    // Extended arithmetic so the carry-out is not lost.
    wire [WIDTH:0] sum  = {1'b0, a} + {1'b0, b};
    wire [WIDTH:0] diff = {1'b0, a} - {1'b0, b};

    assign zero     = (result == {WIDTH{1'b0}});
    assign negative = result[WIDTH-1];
    assign eq       = (a == b);
    assign gt       = (a >  b);
    assign lt       = (a <  b);

    always @* begin
        result   = {WIDTH{1'b0}};
        carry    = 1'b0;
        overflow = 1'b0;
        case (opcode)
            OP_ADD: begin
                result   = sum[WIDTH-1:0];
                carry    = sum[WIDTH];
                // Overflow: same-sign operands, opposite-sign result.
                overflow = (a[WIDTH-1] == b[WIDTH-1]) &&
                           (result[WIDTH-1] != a[WIDTH-1]);
            end
            OP_SUB: begin
                result   = diff[WIDTH-1:0];
                carry    = ~diff[WIDTH];   // 1 = no borrow
                // Overflow: different-sign operands, result sign != A's.
                overflow = (a[WIDTH-1] != b[WIDTH-1]) &&
                           (result[WIDTH-1] != a[WIDTH-1]);
            end
            OP_AND: result = a & b;
            OP_OR:  result = a | b;
            OP_XOR: result = a ^ b;
            OP_NOT: result = ~a;
            OP_SHL: begin
                result = {a[WIDTH-2:0], 1'b0};
                carry  = a[WIDTH-1];
            end
            OP_SHR: begin
                result = {1'b0, a[WIDTH-1:1]};
                carry  = a[0];
            end
            OP_SLT: result = ($signed(a) < $signed(b)) ?
                             {{(WIDTH-1){1'b0}}, 1'b1} : {WIDTH{1'b0}};
            default: result = {WIDTH{1'b0}};
        endcase
    end

endmodule

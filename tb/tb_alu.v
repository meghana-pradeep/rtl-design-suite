//=============================================================================
// tb_alu.v -- Self-checking testbench for alu
//
// Directed corner cases plus randomized stimulus, all checked against an
// independent golden model computed inside this testbench. Prints a
// PASS/FAIL summary with check counts and fails the simulation ($fatal)
// if any check fails, so `make test` returns a non-zero status.
//=============================================================================
`timescale 1ns/1ps

module tb_alu;

    localparam WIDTH = 8;

    reg  [WIDTH-1:0] a, b;
    reg  [3:0]       opcode;
    wire [WIDTH-1:0] result;
    wire             zero, negative, carry, overflow, eq, gt, lt;

    integer checks, errors, i, seed;
    reg [WIDTH-1:0] exp_result;
    reg             exp_carry, exp_overflow;
    reg [WIDTH:0]   ext;

    alu #(.WIDTH(WIDTH)) dut (
        .a(a), .b(b), .opcode(opcode), .result(result),
        .zero(zero), .negative(negative), .carry(carry),
        .overflow(overflow), .eq(eq), .gt(gt), .lt(lt)
    );

    // Golden model + comparison for one stimulus vector.
    task check(input [WIDTH-1:0] ta, input [WIDTH-1:0] tb,
               input [3:0] top);
        begin
            a = ta; b = tb; opcode = top;
            #1;  // let combinational logic settle
            exp_carry = 1'b0; exp_overflow = 1'b0;
            case (top)
                4'b0000: begin
                    ext = {1'b0, ta} + {1'b0, tb};
                    exp_result = ext[WIDTH-1:0];
                    exp_carry  = ext[WIDTH];
                    exp_overflow = (ta[WIDTH-1] == tb[WIDTH-1]) &&
                                   (exp_result[WIDTH-1] != ta[WIDTH-1]);
                end
                4'b0001: begin
                    ext = {1'b0, ta} - {1'b0, tb};
                    exp_result = ext[WIDTH-1:0];
                    exp_carry  = ~ext[WIDTH];
                    exp_overflow = (ta[WIDTH-1] != tb[WIDTH-1]) &&
                                   (exp_result[WIDTH-1] != ta[WIDTH-1]);
                end
                4'b0010: exp_result = ta & tb;
                4'b0011: exp_result = ta | tb;
                4'b0100: exp_result = ta ^ tb;
                4'b0101: exp_result = ~ta;
                4'b0110: begin
                    exp_result = ta << 1;
                    exp_carry  = ta[WIDTH-1];
                end
                4'b0111: begin
                    exp_result = ta >> 1;
                    exp_carry  = ta[0];
                end
                4'b1000: exp_result = ($signed(ta) < $signed(tb)) ? 8'd1 : 8'd0;
                default: exp_result = {WIDTH{1'b0}};
            endcase

            checks = checks + 1;
            if (result !== exp_result || carry !== exp_carry ||
                overflow !== exp_overflow ||
                zero !== (exp_result == 0) ||
                negative !== exp_result[WIDTH-1] ||
                eq !== (ta == tb) || gt !== (ta > tb) || lt !== (ta < tb)) begin
                errors = errors + 1;
                $display("FAIL: opcode=%b a=%0d (0x%02h) b=%0d (0x%02h) -> result=0x%02h (exp 0x%02h) carry=%b (exp %b) overflow=%b (exp %b) zero=%b negative=%b eq=%b gt=%b lt=%b",
                         top, ta, ta, tb, tb, result, exp_result,
                         carry, exp_carry, overflow, exp_overflow,
                         zero, negative, eq, gt, lt);
            end
        end
    endtask

    initial begin
        checks = 0; errors = 0; seed = 32'hC0FFEE;
        a = 0; b = 0; opcode = 0;

        // ---- Directed: arithmetic corners ----
        check(8'd0,   8'd0,   4'b0000);  // 0 + 0, zero flag
        check(8'd10,  8'd20,  4'b0000);
        check(8'd255, 8'd1,   4'b0000);  // carry out, wraps to 0
        check(8'd127, 8'd1,   4'b0000);  // signed overflow (+127 + 1)
        check(8'h80,  8'hFF,  4'b0000);  // -128 + -1 overflow + carry
        check(8'd20,  8'd10,  4'b0001);
        check(8'd10,  8'd20,  4'b0001);  // borrow, negative result
        check(8'd5,   8'd5,   4'b0001);  // zero, no borrow
        check(8'h80,  8'd1,   4'b0001);  // -128 - 1 signed overflow
        check(8'd127, 8'hFF,  4'b0001);  // 127 - (-1) signed overflow

        // ---- Directed: logic ----
        check(8'hF0, 8'h0F, 4'b0010);
        check(8'hF0, 8'h0F, 4'b0011);
        check(8'hAA, 8'hFF, 4'b0100);
        check(8'hAA, 8'h55, 4'b0100);    // XOR to zero
        check(8'h0F, 8'h00, 4'b0101);    // NOT
        check(8'h00, 8'h00, 4'b0101);    // NOT 0 = 0xFF, negative

        // ---- Directed: shifts ----
        check(8'h81, 8'd0, 4'b0110);     // SHL, carry = old MSB
        check(8'h40, 8'd0, 4'b0110);     // SHL into sign bit
        check(8'h81, 8'd0, 4'b0111);     // SHR, carry = old LSB
        check(8'h01, 8'd0, 4'b0111);     // SHR to zero

        // ---- Directed: signed compare (SLT) + eq/gt/lt ----
        check(8'd5,   8'd10,  4'b1000);  // 5 < 10
        check(8'd10,  8'd5,   4'b1000);
        check(8'hFF,  8'd1,   4'b1000);  // -1 < 1 signed (255 > 1 unsigned)
        check(8'd7,   8'd7,   4'b1000);  // equal
        check(8'd0,   8'd0,   4'b1111);  // unused opcode -> 0

        // ---- Randomized against the golden model ----
        for (i = 0; i < 1000; i = i + 1)
            check($random(seed), $random(seed), $random(seed) % 9);

        if (errors == 0)
            $display("PASS: tb_alu (%0d checks, 0 errors)", checks);
        else begin
            $display("FAIL: tb_alu (%0d checks, %0d errors)", checks, errors);
            $fatal(1, "tb_alu failed");
        end
        $finish;
    end

endmodule

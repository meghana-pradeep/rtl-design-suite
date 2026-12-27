//=============================================================================
// tb_universal_shift_register.v -- Self-checking testbench
//
// Exercises every mode of the universal shift register and, through them,
// the SISO / SIPO / PISO / PIPO configurations:
//   PIPO: parallel load, read q
//   SIPO: shift a serial pattern in, read q
//   PISO: parallel load, shift out and compare the serial stream
//   SISO: shift in and out simultaneously, stream emerges WIDTH cycles later
//   hold + synchronous reset are checked too.
//=============================================================================
`timescale 1ns/1ps

module tb_universal_shift_register;

    localparam WIDTH = 8;
    localparam HOLD = 2'b00, RIGHT = 2'b01, LEFT = 2'b10, LOAD = 2'b11;

    reg              clk, rst, serial_in_r, serial_in_l;
    reg  [1:0]       mode;
    reg  [WIDTH-1:0] data_in;
    wire [WIDTH-1:0] q;
    wire             serial_out_r, serial_out_l;

    integer checks, errors, i;
    reg [WIDTH-1:0] pattern;
    reg             expected_bit;

    universal_shift_register #(.WIDTH(WIDTH)) dut (
        .clk(clk), .rst(rst), .mode(mode),
        .serial_in_r(serial_in_r), .serial_in_l(serial_in_l),
        .data_in(data_in), .q(q),
        .serial_out_r(serial_out_r), .serial_out_l(serial_out_l)
    );

    always #5 clk = ~clk;

    task step(input trst, input [1:0] tmode, input tsr, input tsl,
              input [WIDTH-1:0] tdata, input [WIDTH-1:0] expected);
        begin
            @(negedge clk);
            rst = trst; mode = tmode;
            serial_in_r = tsr; serial_in_l = tsl; data_in = tdata;
            @(posedge clk); #1;
            checks = checks + 1;
            if (q !== expected) begin
                errors = errors + 1;
                $display("FAIL: rst=%b mode=%b sr=%b sl=%b data=0x%02h -> q=0x%02h (exp 0x%02h) at t=%0t",
                         trst, tmode, tsr, tsl, tdata, q, expected, $time);
            end
        end
    endtask

    initial begin
        checks = 0; errors = 0;
        clk = 0; rst = 0; mode = HOLD;
        serial_in_r = 0; serial_in_l = 0; data_in = 0;

        // Reset
        step(1, HOLD, 0, 0, 8'hFF, 8'h00);

        // PIPO: parallel load
        step(0, LOAD, 0, 0, 8'b1011_0011, 8'b1011_0011);

        // Hold: inputs change, q must not
        step(0, HOLD, 1, 1, 8'h00, 8'b1011_0011);
        step(0, HOLD, 0, 0, 8'hFF, 8'b1011_0011);

        // Shift left by one, 0 in at LSB; then 1 in at LSB
        step(0, LEFT, 0, 0, 0, 8'b0110_0110);
        step(0, LEFT, 0, 1, 0, 8'b1100_1101);

        // Shift right by one, 1 in at MSB; then 0 in at MSB
        step(0, RIGHT, 1, 0, 0, 8'b1110_0110);
        step(0, RIGHT, 0, 0, 0, 8'b0111_0011);

        // SIPO (shift left): serial pattern in at LSB, read parallel q.
        // First bit sent ends up at the MSB after WIDTH shifts.
        step(1, HOLD, 0, 0, 0, 8'h00);
        pattern = 8'b1101_0110;
        for (i = WIDTH-1; i >= 0; i = i - 1) begin
            @(negedge clk);
            rst = 0; mode = LEFT; serial_in_l = pattern[i];
            @(posedge clk); #1;
        end
        checks = checks + 1;
        if (q !== pattern) begin
            errors = errors + 1;
            $display("FAIL: SIPO q=0x%02h (exp 0x%02h)", q, pattern);
        end

        // PISO (shift left): load, then the MSB-first stream must match.
        pattern = 8'b1001_0111;
        step(0, LOAD, 0, 0, pattern, pattern);
        for (i = WIDTH-1; i >= 0; i = i - 1) begin
            // Bit leaving on this shift is the current MSB.
            checks = checks + 1;
            if (serial_out_r !== pattern[i]) begin
                errors = errors + 1;
                $display("FAIL: PISO bit %0d = %b (exp %b)", i, serial_out_r, pattern[i]);
            end
            step(0, LEFT, 0, 0, 0, (pattern << (WIDTH - i)) & 8'hFF);
        end

        // SISO (shift right): bits in at MSB emerge at serial_out_l
        // WIDTH cycles later, in the order they were sent.
        step(1, HOLD, 0, 0, 0, 8'h00);
        pattern = 8'b0110_1001;
        for (i = 0; i < 2*WIDTH; i = i + 1) begin
            @(negedge clk);
            rst = 0; mode = RIGHT;
            serial_in_r = (i < WIDTH) ? pattern[WIDTH-1-i] : 1'b0;
            // Before this edge, serial_out_l is the bit about to leave.
            // The first WIDTH bits leaving are the reset zeros; the pattern
            // then emerges MSB-first.
            expected_bit = (i < WIDTH) ? 1'b0 : pattern[2*WIDTH-1-i];
            checks = checks + 1;
            if (serial_out_l !== expected_bit) begin
                errors = errors + 1;
                $display("FAIL: SISO cycle %0d serial_out_l=%b (exp %b)",
                         i, serial_out_l, expected_bit);
            end
            @(posedge clk); #1;
        end
        checks = checks + 1;
        if (q !== 8'h00) begin
            errors = errors + 1;
            $display("FAIL: SISO final q=0x%02h (exp 0x00)", q);
        end

        // Reset beats load
        step(0, LOAD, 0, 0, 8'hA5, 8'hA5);
        step(1, LOAD, 0, 0, 8'hA5, 8'h00);

        if (errors == 0)
            $display("PASS: tb_universal_shift_register (%0d checks, 0 errors)", checks);
        else begin
            $display("FAIL: tb_universal_shift_register (%0d checks, %0d errors)", checks, errors);
            $fatal(1, "tb_universal_shift_register failed");
        end
        $finish;
    end

endmodule

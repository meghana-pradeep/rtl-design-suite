//=============================================================================
// tb_up_down_counter.v -- Self-checking testbench for up_down_counter
//
// Covers synchronous reset, count up/down, enable hold, parallel load,
// priority (rst > load > enable), wrap-around at both ends and the
// terminal_count output. Inputs are driven on the falling edge and outputs
// checked just after the rising edge, avoiding race conditions.
//=============================================================================
`timescale 1ns/1ps

module tb_up_down_counter;

    localparam WIDTH = 4;   // small width so wrap-around is quick to reach

    reg              clk, rst, en, load, up_down;
    reg  [WIDTH-1:0] data_in;
    wire [WIDTH-1:0] count;
    wire             terminal_count;

    integer checks, errors, i;

    up_down_counter #(.WIDTH(WIDTH)) dut (
        .clk(clk), .rst(rst), .en(en), .load(load), .up_down(up_down),
        .data_in(data_in), .count(count), .terminal_count(terminal_count)
    );

    always #5 clk = ~clk;

    // Advance one cycle with the given controls, then check the count.
    task step(input trst, input ten, input tload, input tup,
              input [WIDTH-1:0] tdata, input [WIDTH-1:0] expected);
        begin
            @(negedge clk);
            rst = trst; en = ten; load = tload; up_down = tup; data_in = tdata;
            @(posedge clk); #1;
            checks = checks + 1;
            if (count !== expected) begin
                errors = errors + 1;
                $display("FAIL: rst=%b en=%b load=%b up=%b data=%0d -> count=%0d (exp %0d) at t=%0t",
                         trst, ten, tload, tup, tdata, count, expected, $time);
            end
        end
    endtask

    task check_tc(input expected);
        begin
            checks = checks + 1;
            if (terminal_count !== expected) begin
                errors = errors + 1;
                $display("FAIL: terminal_count=%b (exp %b) count=%0d up_down=%b at t=%0t",
                         terminal_count, expected, count, up_down, $time);
            end
        end
    endtask

    initial begin
        checks = 0; errors = 0;
        clk = 0; rst = 0; en = 0; load = 0; up_down = 1; data_in = 0;

        // Synchronous reset
        step(1, 0, 0, 1, 0, 0);
        check_tc(0);                       // up mode, count=0: not terminal

        // Count up 1..5
        for (i = 1; i <= 5; i = i + 1)
            step(0, 1, 0, 1, 0, i[WIDTH-1:0]);

        // Enable low: hold
        step(0, 0, 0, 1, 0, 5);
        step(0, 0, 0, 0, 0, 5);

        // Parallel load (load beats enable)
        step(0, 1, 1, 1, 14, 14);
        step(0, 1, 0, 1, 0, 15);
        check_tc(1);                       // up mode at max
        step(0, 1, 0, 1, 0, 0);            // wrap 15 -> 0
        check_tc(0);

        // Count down and wrap 0 -> 15
        step(0, 1, 0, 0, 0, 15);
        check_tc(0);                       // down mode at 15: not terminal
        step(0, 1, 0, 0, 0, 14);
        step(0, 0, 1, 0, 1, 1);            // load 1 (down mode)
        step(0, 1, 0, 0, 0, 0);
        check_tc(1);                       // down mode at 0: terminal

        // Reset beats load and enable
        step(0, 0, 1, 1, 9, 9);
        step(1, 1, 1, 1, 9, 0);

        // Full up sweep 0 -> 15 -> 0 with terminal check at the top
        for (i = 1; i <= 15; i = i + 1)
            step(0, 1, 0, 1, 0, i[WIDTH-1:0]);
        check_tc(1);
        step(0, 1, 0, 1, 0, 0);

        if (errors == 0)
            $display("PASS: tb_up_down_counter (%0d checks, 0 errors)", checks);
        else begin
            $display("FAIL: tb_up_down_counter (%0d checks, %0d errors)", checks, errors);
            $fatal(1, "tb_up_down_counter failed");
        end
        $finish;
    end

endmodule

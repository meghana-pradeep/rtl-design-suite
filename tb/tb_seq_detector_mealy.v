//=============================================================================
// tb_seq_detector_mealy.v -- Self-checking testbench for the Mealy detector
//
// Same streams as the Moore testbench, but the check point differs: for a
// Mealy machine `detected` is combinational on (state, din), so it must be
// high BEFORE the rising edge that samples the final pattern bit -- one
// cycle earlier than the Moore output. The testbench therefore checks the
// output after presenting each bit but before clocking it in. It also
// verifies that the output follows din mid-cycle (the defining Mealy
// behaviour): with prefix "101" matched, toggling din toggles detected
// without any clock edge.
//=============================================================================
`timescale 1ns/1ps

module tb_seq_detector_mealy;

    reg  clk, rst, din;
    wire detected;

    integer checks, errors, detections;

    seq_detector_mealy dut (.clk(clk), .rst(rst), .din(din), .detected(detected));

    always #5 clk = ~clk;

    // Present one bit, check the combinational Mealy output, then clock it.
    task feed(input bit_in, input expected);
        begin
            @(negedge clk); din = bit_in; rst = 0;
            #1;  // combinational settle, still before the rising edge
            checks = checks + 1;
            if (detected) detections = detections + 1;
            if (detected !== expected) begin
                errors = errors + 1;
                $display("FAIL: din=%b -> detected=%b (exp %b) before edge at t=%0t",
                         bit_in, detected, expected, $time);
            end
            @(posedge clk); #1;
        end
    endtask

    task do_reset;
        begin
            @(negedge clk); rst = 1; din = 0;
            @(posedge clk); #1;
            checks = checks + 1;
            if (detected !== 1'b0) begin
                errors = errors + 1;
                $display("FAIL: detected=%b after reset (exp 0)", detected);
            end
            @(negedge clk); rst = 0;
        end
    endtask

    initial begin
        checks = 0; errors = 0; detections = 0;
        clk = 0; rst = 0; din = 0;

        // Exact match: detected rises with the 4th bit, before its edge
        do_reset;
        feed(1,0); feed(0,0); feed(1,0); feed(1,1);
        feed(0,0);

        // No match
        do_reset;
        feed(0,0); feed(0,0); feed(1,0); feed(0,0); feed(0,0); feed(1,0);

        // Overlapping: 1011011 -> detections on bits 4 and 7
        do_reset;
        feed(1,0); feed(0,0); feed(1,0); feed(1,1);
        feed(0,0); feed(1,0); feed(1,1);

        // Fallback: 101011
        do_reset;
        feed(1,0); feed(0,0); feed(1,0); feed(0,0); feed(1,0); feed(1,1);

        // Repeated leading 1s: 11011
        do_reset;
        feed(1,0); feed(1,0); feed(0,0); feed(1,0); feed(1,1);

        // Back-to-back: 10111011 -> detections on bits 4 and 8
        do_reset;
        feed(1,0); feed(0,0); feed(1,0); feed(1,1);
        feed(1,0); feed(0,0); feed(1,0); feed(1,1);

        // Mealy signature: output follows din with no clock edge.
        // Match prefix "101", then toggle din 1 -> 0 -> 1 mid-cycle.
        do_reset;
        feed(1,0); feed(0,0); feed(1,0);   // now in S3 ("101" matched)
        @(negedge clk); din = 1; #1;
        checks = checks + 1;
        if (detected !== 1'b1) begin
            errors = errors + 1;
            $display("FAIL: Mealy output did not rise with din=1 in S3");
        end
        din = 0; #1;
        checks = checks + 1;
        if (detected !== 1'b0) begin
            errors = errors + 1;
            $display("FAIL: Mealy output did not fall when din returned to 0");
        end
        din = 1; #1;
        checks = checks + 1;
        if (detected !== 1'b1) begin
            errors = errors + 1;
            $display("FAIL: Mealy output did not rise again with din=1");
        end
        @(posedge clk); #1;   // consume the final 1 -> overlap state S1
        feed(0,0); feed(1,0); feed(1,1);   // 1011 again via overlap

        // Reset mid-pattern: 101, reset, 1 = no detection
        do_reset;
        feed(1,0); feed(0,0); feed(1,0);
        do_reset;
        feed(1,0);
        feed(0,0); feed(1,0); feed(1,1);

        if (errors == 0)
            $display("PASS: tb_seq_detector_mealy (%0d checks, 0 errors, %0d detections)",
                     checks, detections);
        else begin
            $display("FAIL: tb_seq_detector_mealy (%0d checks, %0d errors)", checks, errors);
            $fatal(1, "tb_seq_detector_mealy failed");
        end
        $finish;
    end

endmodule

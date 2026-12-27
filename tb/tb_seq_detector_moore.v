//=============================================================================
// tb_seq_detector_moore.v -- Self-checking testbench for the Moore detector
//
// Feeds bit streams one bit per clock and checks `detected` after every
// rising edge. For a Moore machine the output is high during the cycle
// AFTER the final pattern bit is sampled. Streams cover: exact match,
// no match, overlapping matches (1011011 -> two detections), partial
// matches that fall back (1010...), repeated leading 1s (11011) and reset
// in the middle of a partial match.
//=============================================================================
`timescale 1ns/1ps

module tb_seq_detector_moore;

    reg  clk, rst, din;
    wire detected;

    integer checks, errors, detections;

    seq_detector_moore dut (.clk(clk), .rst(rst), .din(din), .detected(detected));

    always #5 clk = ~clk;

    // Present one bit, clock it in, then check the Moore output.
    task feed(input bit_in, input expected);
        begin
            @(negedge clk); din = bit_in; rst = 0;
            @(posedge clk); #1;
            checks = checks + 1;
            if (detected) detections = detections + 1;
            if (detected !== expected) begin
                errors = errors + 1;
                $display("FAIL: din=%b -> detected=%b (exp %b) at t=%0t",
                         bit_in, detected, expected, $time);
            end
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

        // Exact match: 1 0 1 1 -> detected after the 4th bit only
        do_reset;
        feed(1,0); feed(0,0); feed(1,0); feed(1,1);
        feed(0,0);   // output drops again the next cycle

        // No match
        do_reset;
        feed(0,0); feed(0,0); feed(1,0); feed(0,0); feed(0,0); feed(1,0);

        // Overlapping: 1011011 contains 1011 at bits 1-4 and 4-7
        do_reset;
        feed(1,0); feed(0,0); feed(1,0); feed(1,1);
        feed(0,0); feed(1,0); feed(1,1);

        // Fallback: 101011 -> "1010" falls back to prefix "10", then 11 hits
        do_reset;
        feed(1,0); feed(0,0); feed(1,0); feed(0,0); feed(1,0); feed(1,1);

        // Repeated leading 1s: 11011
        do_reset;
        feed(1,0); feed(1,0); feed(0,0); feed(1,0); feed(1,1);

        // Back-to-back with shared suffix: 10111011 (bits 1-4 and 5-8,
        // the 5th bit '1' starts the second match via the overlap path)
        do_reset;
        feed(1,0); feed(0,0); feed(1,0); feed(1,1);
        feed(1,0); feed(0,0); feed(1,0); feed(1,1);

        // Reset mid-pattern clears the partial match: 101, reset, 1 = no hit
        do_reset;
        feed(1,0); feed(0,0); feed(1,0);
        do_reset;
        feed(1,0);
        // ...and a full pattern after reset still works
        feed(0,0); feed(1,0); feed(1,1);

        if (errors == 0)
            $display("PASS: tb_seq_detector_moore (%0d checks, 0 errors, %0d detections)",
                     checks, detections);
        else begin
            $display("FAIL: tb_seq_detector_moore (%0d checks, %0d errors)", checks, errors);
            $fatal(1, "tb_seq_detector_moore failed");
        end
        $finish;
    end

endmodule

//=============================================================================
// tb_pwm_generator.v -- Self-checking testbench for pwm_generator
//
// Counts how many cycles the output is high over whole PWM periods and
// compares against the programmed duty: 25%, 50%, 0%, 100% (duty = period),
// period = 0 (disabled), plus enable freeze and reset.
//=============================================================================
`timescale 1ns/1ps

module tb_pwm_generator;

    localparam WIDTH = 8;

    reg              clk, rst, en;
    reg  [WIDTH-1:0] period, duty;
    wire             pwm;

    integer checks, errors, i, high_count;

    pwm_generator #(.WIDTH(WIDTH)) dut (
        .clk(clk), .rst(rst), .en(en), .period(period), .duty(duty), .pwm(pwm)
    );

    always #5 clk = ~clk;

    // Reset, then count high cycles over `cycles` clocks (sampled just
    // after each rising edge) and compare with the expected count.
    // Because the counter starts at 0 after reset, any whole number of
    // periods contains exactly (cycles/period)*duty high samples.
    task measure(input [WIDTH-1:0] tperiod, input [WIDTH-1:0] tduty,
                 input integer cycles, input integer expected_high);
        begin
            @(negedge clk);
            rst = 1; en = 1; period = tperiod; duty = tduty;
            @(posedge clk); #1;              // counter now 0
            @(negedge clk); rst = 0;
            high_count = 0;
            for (i = 0; i < cycles; i = i + 1) begin
                @(posedge clk); #1;
                if (pwm) high_count = high_count + 1;
            end
            checks = checks + 1;
            if (high_count !== expected_high) begin
                errors = errors + 1;
                $display("FAIL: period=%0d duty=%0d over %0d cycles -> %0d high (exp %0d)",
                         tperiod, tduty, cycles, high_count, expected_high);
            end
        end
    endtask

    initial begin
        checks = 0; errors = 0;
        clk = 0; rst = 0; en = 1; period = 0; duty = 0;

        measure(100, 25, 200, 50);    // 25% duty, two periods
        measure(10,   5,  50, 25);    // 50% duty
        measure(10,   0,  20,  0);    // 0% duty: always low
        measure(10,  10,  20, 20);    // duty = period: always high
        measure(4,    1,  16,  4);    // small period
        measure(0,    5,  10,  0);    // period 0: disabled

        // Enable freeze: output and counter hold while en = 0.
        @(negedge clk); rst = 1; en = 1; period = 10; duty = 5;
        @(posedge clk); #1;
        @(negedge clk); rst = 0;
        repeat (3) @(posedge clk);    // counter advances into the high region
        #1;
        @(negedge clk); en = 0;
        high_count = pwm;
        repeat (5) begin
            @(posedge clk); #1;
            checks = checks + 1;
            if (pwm !== high_count[0]) begin
                errors = errors + 1;
                $display("FAIL: pwm changed while en=0 (now %b, was %b)", pwm, high_count[0]);
            end
        end

        if (errors == 0)
            $display("PASS: tb_pwm_generator (%0d checks, 0 errors)", checks);
        else begin
            $display("FAIL: tb_pwm_generator (%0d checks, %0d errors)", checks, errors);
            $fatal(1, "tb_pwm_generator failed");
        end
        $finish;
    end

endmodule

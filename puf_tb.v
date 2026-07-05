`timescale 1ns/1ps

module puf_tb;
    // Testbench signals
    reg clk_sys;
    reg enable;
    reg [1:0] challenge_in;
    wire puf_response;

    // Corrected instantiation: Explicitly mapping each port
    puf_top uut (
        .clk_sys(clk_sys),
        .enable(enable),
        .challenge_in(challenge_in),
        .puf_response(puf_response)
    );

    // 1. Generate System Clock (100MHz = 10ns period)
    always #5 clk_sys = ~clk_sys;

    initial begin
        // Initialize Inputs
        clk_sys = 0;
        enable = 0;
        challenge_in = 2'b00;

        // Wait for global reset
        #100;

        // --- TEST CASE: Challenge 01 ---
        // Comparing osc0 (1.00ns) and osc2 (0.95ns)
        $display("Starting Test: Challenge 01");
        enable = 1;
        challenge_in = 2'b01;

        // Wait for the measurement window to close
        // (ref_timer limit is 500 cycles * 10ns = 5000ns)
        #5500; 

        $display("Time=%0t | Challenge=01 | Response=%b", $time, puf_response);

        // Reset for next test
        enable = 0;
        #100;

        // --- TEST CASE: Challenge 10 ---
        // Comparing osc1 (1.05ns) and osc3 (1.01ns)
        $display("Starting Test: Challenge 10");
        enable = 1;
        challenge_in = 2'b10;

        #5500;

        $display("Time=%0t | Challenge=10 | Response=%b", $time, puf_response);

        $display("Simulation Finished.");
        $finish;
    end

    // Monitor internal counts to see the "Race" in the console
    initial begin
        $monitor("At Time %t: count_a = %d, count_b = %d, response = %b", 
                 $time, uut.count_a, uut.count_b, puf_response);
    end

endmodule

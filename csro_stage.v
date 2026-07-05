`timescale 1ns / 1ps

// 5-Stage Ring Oscillator with Synthesis Attributes
module csro_stage (
    input wire enable,
    output wire clk_out
);
    // (* KEEP = "TRUE" *) ensures the compiler doesn't optimize the loop away
    (* KEEP = "TRUE" *) wire w1, w2, w3, w4, w5;
    parameter STAGE_DELAY = 1.0; 

    assign #STAGE_DELAY w1 = enable ? ~w5 : 1'b0;
    assign #STAGE_DELAY w2 = ~w1;
    assign #STAGE_DELAY w3 = ~w2;
    assign #STAGE_DELAY w4 = ~w3;
    assign #STAGE_DELAY w5 = ~w4;

    assign clk_out = w5;
endmodule

module puf_top (
    input wire clk_sys,
    input wire enable,
    input wire [1:0] challenge_in,
    output reg puf_response
);
    wire [3:0] ro_clks;
    reg clk_a, clk_b;
    reg [7:0] count_a, count_b;
    reg [7:0] ref_timer;

    // Instantiate 4 ROs with different delays to simulate process variation
    csro_stage #(.STAGE_DELAY(1.00)) osc0 (.enable(enable), .clk_out(ro_clks[0]));
    csro_stage #(.STAGE_DELAY(1.05)) osc1 (.enable(enable), .clk_out(ro_clks[1]));
    csro_stage #(.STAGE_DELAY(0.95)) osc2 (.enable(enable), .clk_out(ro_clks[2]));
    csro_stage #(.STAGE_DELAY(1.01)) osc3 (.enable(enable), .clk_out(ro_clks[3]));

    // Challenge MUX
    always @(*) begin
        case(challenge_in)
            2'b00: begin clk_a = ro_clks[0]; clk_b = ro_clks[1]; end
            2'b01: begin clk_a = ro_clks[0]; clk_b = ro_clks[2]; end
            2'b10: begin clk_a = ro_clks[1]; clk_b = ro_clks[3]; end
            default: begin clk_a = ro_clks[2]; clk_b = ro_clks[3]; end
        endcase
    end

    // ASYNCHRONOUS COUNTERS: Count actual edges of RO signals
    always @(posedge clk_a or negedge enable) begin
        if (!enable) count_a <= 8'd0;
        else if (ref_timer < 8'd100) count_a <= count_a + 1'b1;
    end

    always @(posedge clk_b or negedge enable) begin
        if (!enable) count_b <= 8'd0;
        else if (ref_timer < 8'd100) count_b <= count_b + 1'b1;
    end

    // REFERENCE TIMER: Controls the measurement window
    always @(posedge clk_sys or negedge enable) begin
        if (!enable) begin
            ref_timer <= 8'd0;
            puf_response <= 1'b0;
        end else if (ref_timer < 8'd100) begin
            ref_timer <= ref_timer + 1'b1;
        end else begin
            // FINAL COMPARISON after window closes
            puf_response <= (count_a > count_b);
        end
    end
endmodule


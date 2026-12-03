`timescale 1ns / 1ps
module div_freq #(
    parameter HALF_PERIOD_COUNTS = 4
)(
    input wire clk_in,
    input wire reset,
    output reg clk_out
);
    reg [7:0] count;

    always @(posedge reset or posedge clk_in) begin
        if (reset) begin
            clk_out <= 1'b0;
            count   <= 8'd0;
        end else begin
            if (count >= HALF_PERIOD_COUNTS) begin
                clk_out <= ~clk_out;
                count   <= 8'd0;
            end else begin
                count   <= count + 8'd1;
            end
        end
    end
endmodule

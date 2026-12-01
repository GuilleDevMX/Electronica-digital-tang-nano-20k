`timescale 1ns / 1ps
module edge_detector(
    input wire clk,
    input wire rst,
    input wire sig_in,
    output wire pos_edge
);
    reg d1 = 1'b0;
    reg d2 = 1'b0;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            d1 <= 1'b0;
            d2 <= 1'b0;
        end else begin
            d1 <= sig_in;
            d2 <= d1;
        end
    end

    assign pos_edge = d1 && !d2;
endmodule

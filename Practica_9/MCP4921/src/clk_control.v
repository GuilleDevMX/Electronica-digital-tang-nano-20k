`timescale 1ns / 1ps
module clk_control(clk_in,clk_out,count);
    input [4:0]count;
    input clk_in;
    output wire clk_out;
    assign clk_out = (count < 5'd16)? clk_in: 0;
endmodule

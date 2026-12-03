`timescale 1ns / 1ps
module shift_reg_rx(
    input wire clk,
    input wire clear,
    input wire shift_en,
    input wire last_bit,
    input wire end_char_rx,
    input wire rx,
    output wire [7:0] payload_rx,
    output wire rx_error
);

    reg [9:0] tmp = 10'b1111111111;
    reg [9:0] data_rx = 10'b1111111111;

    always @(posedge clear or posedge clk) begin
        if (clear) begin
            tmp <= 10'b1111111111;
            data_rx <= 10'b1111111111;
        end
        else if (shift_en) begin
            tmp <= {rx, tmp[9:1]};
            if (last_bit) begin
                data_rx <= {rx, tmp[9:1]};
            end
        end
    end
    
    assign payload_rx = data_rx[8:1];
    assign rx_error = (data_rx[0] != 1'b0) || (data_rx[9] != 1'b1);
endmodule

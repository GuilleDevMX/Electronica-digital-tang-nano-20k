`timescale 1ns / 1ps
module counter_tx(
    input wire pulse,
    input wire clear,
    input wire read_en,
    output reg [5:0] address = 6'd0,
    output reg end_char = 1'b1
);
    reg [5:0] counter = 6'd0;

    always @(posedge pulse or posedge clear) begin
        if (clear) begin
            counter <= 6'd0;
            address <= 6'd0;
            end_char <= 1'b1;
        end
        else if (!read_en) begin
            counter <= 6'd0;
            end_char <= 1'b1;
        end
        else if (counter == 6'd10 && address <= 6'd62) begin
            counter <= 6'd0;
            address <= address + 6'd1;
            end_char <= 1'b1;
        end
        else begin
            end_char <= 1'b0;
            counter <= counter + 6'd1;
        end
    end
endmodule

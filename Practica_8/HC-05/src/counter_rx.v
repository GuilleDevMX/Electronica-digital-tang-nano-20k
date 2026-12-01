`timescale 1ns / 1ps
module counter_rx(
    input wire pulse,
    input wire clear,
    input wire rx,
    output reg [5:0] address_rx = 6'd0,
    output reg end_char_rx = 1'b0,
    output wire shift_en,
    output wire rx_idle,
    output wire last_bit
);
    reg [5:0] counter = 6'd0;

    assign rx_idle  = (counter == 6'd0);
    assign last_bit = (counter == 6'd9);

    // Habilita la captura de los 10 bits de la trama (1 Start + 8 Datos + 1 Stop: cuentas 0 a 9)
    assign shift_en = (counter == 6'd0) ? (rx == 1'b0) : (counter <= 6'd9);

    always @(posedge pulse or posedge clear) begin
        if (clear) begin
            counter <= 6'd0;
            address_rx <= 6'd0;
            end_char_rx <= 1'b0;
        end
        else if (counter == 6'd0) begin
            end_char_rx <= 1'b0;
            if (rx == 1'b0) begin
                counter <= 6'd1;
            end
        end
        else if (counter == 6'd9) begin
            counter <= 6'd0;
            address_rx <= address_rx + 6'd1;
            end_char_rx <= 1'b1;
        end
        else begin
            end_char_rx <= 1'b0;
            counter <= counter + 6'd1;
        end
    end
endmodule

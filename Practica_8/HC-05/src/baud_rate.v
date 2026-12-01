`timescale 1ns / 1ps
module baud_rate(
    input wire clk,
    input wire clear,
    input wire rx,
    input wire rx_idle,
    output reg delay,
    output reg delay_rx
);

    // parameter nclks = 703; // 38400 Bauds @ 27MHz
    parameter nclks = 2812; // 9600 Bauds @ 27MHz

    reg [11:0] c = 12'd0;
    reg [11:0] c_rx = 12'd0;

    // Sincronizador de 2 etapas para RX
    reg rx_s1 = 1'b1;
    reg rx_s2 = 1'b1;
    always @(posedge clk or posedge clear) begin
        if (clear) begin
            rx_s1 <= 1'b1;
            rx_s2 <= 1'b1;
        end else begin
            rx_s1 <= rx;
            rx_s2 <= rx_s1;
        end
    end

    // Divisor de reloj para TX
    always @(posedge clear or posedge clk) begin
        if (clear)
            c <= 12'd0;
        else if (c >= nclks)
            c <= 12'd0;
        else
            c <= c + 12'd1;
    end

    always @(posedge clk) begin
        delay <= (c == nclks);
    end

    // Divisor de reloj para RX:
    // En reposo (rx_idle=1 y rx=1) se mantiene precargado a mitad de bit (nclks/2).
    // Al caer rx=0 (bit de Start), cuenta medio bit hasta el centro del Start bit,
    // y luego cuenta periodos completos (0..nclks) al centro de cada bit de datos y Stop.
    always @(posedge clear or posedge clk) begin
        if (clear)
            c_rx <= nclks / 2;
        else if (rx_idle && rx_s2)
            c_rx <= nclks / 2;
        else if (c_rx >= nclks)
            c_rx <= 12'd0;
        else
            c_rx <= c_rx + 12'd1;
    end

    always @(posedge clk) begin
        delay_rx <= (c_rx == nclks);
    end

endmodule

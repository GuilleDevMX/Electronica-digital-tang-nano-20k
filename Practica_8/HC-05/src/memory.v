`timescale 1ns / 1ps
module memory(
    input wire clk,
    input wire rst,
    input wire read_en,
    input wire write_en,
    input wire write_pulse,
    input wire clear_msg,
    input wire [5:0] address,
    input wire [7:0] data_in,
    output reg [9:0] data
);

    // Configuracion 8N1 (LSB sale primero por tx)
    localparam STOP_BIT  = 1'b1;
    localparam START_BIT = 1'b0;

    // Mensaje original: "Guillermo Zalapa, Practica 8 - Comunicacion UART - HC-05\n"
    localparam [0:511] MSG_DEFAULT = {
        8'h47, 8'h75, 8'h69, 8'h6C, 8'h6C, 8'h65, 8'h72, 8'h6D, 8'h6F, 8'h20,
        8'h5A, 8'h61, 8'h6C, 8'h61, 8'h70, 8'h61, 8'h2C, 8'h20, 8'h50, 8'h72,
        8'h61, 8'h63, 8'h74, 8'h69, 8'h63, 8'h61, 8'h20, 8'h38, 8'h20, 8'h2D,
        8'h20, 8'h43, 8'h6F, 8'h6D, 8'h75, 8'h6E, 8'h69, 8'h63, 8'h61, 8'h63,
        8'h69, 8'h6F, 8'h6E, 8'h20, 8'h55, 8'h41, 8'h52, 8'h54, 8'h20, 8'h2D,
        8'h20, 8'h48, 8'h43, 8'h2D, 8'h30, 8'h35, 8'h0A, 8'h00, 8'h00, 8'h00,
        8'h00, 8'h00, 8'h00, 8'h00
    };

    reg [0:513] mensaje = {MSG_DEFAULT, 2'b00};
    reg [7:0] payload;

    // Escritura y restauracion del mensaje con rst
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            mensaje <= {MSG_DEFAULT, 2'b00};
        end
        else if (clear_msg) begin
            mensaje <= 514'd0;
        end
        else if (write_pulse) begin
            if (address < 6'd63) begin
                mensaje[address * 8 +: 8] <= data_in;
            end
        end
    end

    // Lectura del mensaje controlada por read_en
    always @(*) begin
        if (read_en && (address < 6'd63)) begin
            payload = mensaje[address * 8 +: 8];
            if (payload != 8'h00)
                data = {STOP_BIT, payload, START_BIT};
            else
                data = 10'b1111111111;
        end else begin
            payload = 8'h00;
            data    = 10'b1111111111;
        end
    end

endmodule

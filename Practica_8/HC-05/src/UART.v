`timescale 1ns / 1ps
module UART(    
    input wire clk,                 // Reloj 27 MHz (Pin 4)
    input wire rst,                 // Reset al mensaje original (Boton S1, Pin 88)
    input wire btn_wr,              // Bandera para sobreescribir mensaje por RX (Boton S2, Pin 87)
    input wire [7:0] dip_switch,    // 8 DIP Switch
    input wire rx,                  // Receptor UART (Pin 71)
    output wire tx,                 // Transmisor UART (Pin 72)
    output wire [3:0] an,           // Control de anodos (4 displays)
    output wire [6:0] seg,          // Segmentos a-g
    output wire dp                  // Punto decimal (dp)
);
    
    // Codigos de recepcion hacia los 4 displays de 7 segmentos:
    // 16'h0000 = En espera / inicio
    // 16'h0001 = Recepcion correcta (OK)
    // 16'hEEEE = Error en la recepcion de datos
    wire [15:0] display_data_w;
    wire [3:0]  dp_w;

    // Señales de Baud Rate y TX
    wire delay_w;
    wire delay_rx_w;
    wire end_char_w;
    wire start_char;
    wire [5:0] address_tx_w;
    wire [9:0] data_w;
    wire tx_clear_w;

    // Señales internas para RX
    wire [5:0] address_rx_w;
    wire end_char_rx_w;
    wire shift_en_rx_w;
    wire rx_idle_w;
    wire last_bit_rx_w;
    wire [7:0] payload_rx_w;
    wire rx_error_w;

    // Señales de detectores de flanco
    wire btn_wr_trig_w;
    wire rx_byte_ready_w;

    // Señales de control hacia el modulo unificado de memoria
    wire       read_en_w;
    wire       write_en_w;
    wire       write_pulse_w;
    wire       clear_msg_w;
    wire [5:0] mem_address_w;
    wire [7:0] mem_data_in_w;

    baud_rate u0(
        .clk(clk), 
        .clear(rst),
        .rx(rx),
        .rx_idle(rx_idle_w),
        .delay(delay_w),
        .delay_rx(delay_rx_w)
    );
    
    counter_tx u1(
        .pulse(delay_w),
        .clear(tx_clear_w),
        .read_en(read_en_w),
        .address(address_tx_w),
        .end_char(end_char_w)
    );
    
    or_module u2(
        .in_one(end_char_w), 
        .in_two(tx_clear_w), 
        .reset_out(start_char)
    );
    
    memory u3(
        .clk(clk),
        .rst(rst),
        .read_en(read_en_w),
        .write_en(write_en_w),
        .write_pulse(write_pulse_w),
        .clear_msg(clear_msg_w),
        .address(mem_address_w),
        .data_in(mem_data_in_w),
        .data(data_w)
    );
    
    shift_reg_tx u4(
        .clk(delay_w),
        .reset(start_char),
        .data(data_w),
        .tx(tx)
    );

    counter_rx u5(
        .pulse(delay_rx_w),
        .clear(rst),
        .rx(rx),
        .address_rx(address_rx_w),
        .end_char_rx(end_char_rx_w),
        .shift_en(shift_en_rx_w),
        .rx_idle(rx_idle_w),
        .last_bit(last_bit_rx_w)
    );

    shift_reg_rx u6(
        .clk(delay_rx_w),
        .clear(rst),
        .shift_en(shift_en_rx_w),
        .last_bit(last_bit_rx_w),
        .end_char_rx(end_char_rx_w),
        .rx(rx),
        .payload_rx(payload_rx_w),
        .rx_error(rx_error_w)
    );

    wire wr_button_in = btn_wr || dip_switch[0];

    edge_detector u7(
        .clk(clk),
        .rst(rst),
        .sig_in(wr_button_in),
        .pos_edge(btn_wr_trig_w)
    );

    edge_detector u8(
        .clk(clk),
        .rst(rst),
        .sig_in(end_char_rx_w),
        .pos_edge(rx_byte_ready_w)
    );

    uart_fsm u9(
        .clk(clk),
        .rst(rst),
        .btn_wr_trig(btn_wr_trig_w),
        .rx_byte_ready(rx_byte_ready_w),
        .payload_rx(payload_rx_w),
        .rx_error(rx_error_w),
        .address_tx(address_tx_w),
        .read_en(read_en_w),
        .write_en(write_en_w),
        .write_pulse(write_pulse_w),
        .clear_msg(clear_msg_w),
        .mem_address(mem_address_w),
        .mem_data_in(mem_data_in_w),
        .tx_clear(tx_clear_w),
        .display_data(display_data_w),
        .dp_reg(dp_w)
    );

    display_multiplexer u10(
        .clk(clk),
        .rst(rst),
        .data(display_data_w),
        .dp_in(dp_w),
        .sel_dig(an),
        .seg(seg),
        .dp(dp)
    );

endmodule

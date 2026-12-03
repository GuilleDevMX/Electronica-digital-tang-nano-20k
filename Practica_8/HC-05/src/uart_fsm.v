`timescale 1ns / 1ps
module uart_fsm(
    input wire clk,
    input wire rst,
    input wire btn_wr_trig,
    input wire rx_byte_ready,
    input wire [7:0] payload_rx,
    input wire rx_error,
    input wire [5:0] address_tx,
    output reg read_en = 1'b1,
    output reg write_en = 1'b0,
    output reg write_pulse = 1'b0,
    output reg clear_msg = 1'b0,
    output wire [5:0] mem_address,
    output reg [7:0] mem_data_in = 8'h00,
    output wire tx_clear,
    output reg [15:0] display_data = 16'h1200,
    output reg [3:0] dp_reg = 4'b0000
);

    localparam [15:0] WORD_TX   = 16'h1200, // "tX  "
                      WORD_IDLE = 16'h3456, // "IdLE" 
                      WORD_REC  = 16'h7680, // "rEC " 
                      WORD_PASS = 16'h9ABB, // "PASS"
                      WORD_ECO  = 16'h68C0, // "ECo " 
                      WORD_ERR  = 16'h6770; // "Err "

    localparam [24:0] TX_SHOW_CLKS    = 25'd27_000_000; // ~1.0 s
    localparam [23:0] RX_TIMEOUT_CLKS = 24'd13_500_000; // ~0.5 s
    localparam [2:0] ECO_IDLE = 3'd0,
                     ECO_E    = 3'd1,
                     ECO_EC   = 3'd2,
                     ECO_ECO  = 3'd3,
                     ECO_CR   = 3'd4,
                     ECO_BAD  = 3'd5;

    reg [2:0]  eco_state      = ECO_IDLE;
    reg [5:0]  wr_addr        = 6'd0;
    reg [5:0]  mem_wr_addr    = 6'd0;
    reg        msg_err        = 1'b0;
    reg [10:0] tx_restart_cnt = 11'd0;
    reg [24:0] tx_show_cnt    = TX_SHOW_CLKS;
    reg [23:0] rx_timeout_cnt = 24'd0;

    assign mem_address = (write_en || write_pulse) ? mem_wr_addr : address_tx;
    assign tx_clear    = rst || (tx_restart_cnt != 11'd0);

    wire is_printable_ascii = (payload_rx >= 8'h20) && (payload_rx <= 8'h7E);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            read_en        <= 1'b1;
            write_en       <= 1'b0;
            write_pulse    <= 1'b0;
            clear_msg      <= 1'b0;
            wr_addr        <= 6'd0;
            mem_wr_addr    <= 6'd0;
            mem_data_in    <= 8'h00;
            msg_err        <= 1'b0;
            dp_reg         <= 4'b0000;
            display_data   <= WORD_TX;
            eco_state      <= ECO_IDLE;
            tx_restart_cnt <= 11'd0;
            tx_show_cnt    <= TX_SHOW_CLKS;
            rx_timeout_cnt <= 24'd0;
        end
        else begin
            write_pulse <= 1'b0;
            clear_msg   <= 1'b0;

            if (tx_restart_cnt != 11'd0)
                tx_restart_cnt <= tx_restart_cnt - 11'd1;

            if (tx_show_cnt != 25'd0) begin
                tx_show_cnt <= tx_show_cnt - 25'd1;
                if (tx_show_cnt == 25'd1 && !write_en && (display_data == WORD_TX))
                    display_data <= WORD_IDLE;
            end

            if (btn_wr_trig) begin
                write_en       <= 1'b1;
                read_en        <= 1'b0;
                clear_msg      <= 1'b1; 
                wr_addr        <= 6'd0;
                mem_wr_addr    <= 6'd0;
                msg_err        <= 1'b0;
                dp_reg         <= 4'b1111;
                display_data   <= WORD_REC;
                eco_state      <= ECO_IDLE;
                tx_show_cnt    <= 25'd0;
                rx_timeout_cnt <= 24'd0;
            end

            else if (write_en) begin
                if (rx_byte_ready) begin
                    rx_timeout_cnt <= 24'd0;

                    if (rx_error) begin
                        dp_reg       <= 4'b0000;
                        write_en     <= 1'b0;
                        read_en      <= 1'b1;
                        display_data <= WORD_ERR;
                    end
                    else if (payload_rx == 8'h0A || payload_rx == 8'h0D) begin
                        if (wr_addr > 6'd0) begin
                            mem_wr_addr  <= wr_addr;
                            mem_data_in  <= 8'h0A;
                            write_pulse  <= 1'b1;
                            dp_reg       <= 4'b0000;
                            write_en     <= 1'b0;
                            read_en      <= 1'b1;
                            display_data <= msg_err ? WORD_ERR : WORD_PASS;
                        end
                    end
                    else if (is_printable_ascii) begin
                        if (wr_addr < 6'd62) begin
                            mem_wr_addr <= wr_addr;
                            mem_data_in <= payload_rx;
                            write_pulse <= 1'b1;
                            wr_addr     <= wr_addr + 6'd1;
                        end
                        else begin
                            mem_wr_addr  <= 6'd62;
                            mem_data_in  <= 8'h0A;
                            write_pulse  <= 1'b1;
                            dp_reg       <= 4'b0000;
                            write_en     <= 1'b0;
                            read_en      <= 1'b1;
                            display_data <= WORD_ERR;
                        end
                    end
                    else begin
                        msg_err <= 1'b1;
                    end
                end
                else if (wr_addr > 6'd0) begin
                    if (rx_timeout_cnt < RX_TIMEOUT_CLKS) begin
                        rx_timeout_cnt <= rx_timeout_cnt + 24'd1;
                    end
                    else begin
                        rx_timeout_cnt <= 24'd0;
                        mem_wr_addr    <= wr_addr;
                        mem_data_in    <= 8'h0A;
                        write_pulse    <= 1'b1;
                        dp_reg         <= 4'b0000;
                        write_en       <= 1'b0;
                        read_en        <= 1'b1;
                        display_data   <= msg_err ? WORD_ERR : WORD_PASS;
                    end
                end
            end
            else begin
                if (rx_byte_ready) begin
                    rx_timeout_cnt <= 24'd0;

                    if (rx_error) begin
                        display_data <= WORD_ERR;
                        eco_state    <= ECO_IDLE;
                    end
                    else begin
                        case (eco_state)
                            ECO_IDLE: begin
                                if (payload_rx == 8'h0A || payload_rx == 8'h0D)
                                    eco_state <= ECO_IDLE;
                                else if (payload_rx == 8'h45 || payload_rx == 8'h65) // 'E' o 'e'
                                    eco_state <= ECO_E;
                                else
                                    eco_state <= ECO_BAD;
                            end
                            ECO_E: begin
                                if (payload_rx == 8'h43 || payload_rx == 8'h63) // 'C' o 'c'
                                    eco_state <= ECO_EC;
                                else if (payload_rx == 8'h0A || payload_rx == 8'h0D) begin
                                    display_data <= WORD_ERR;
                                    eco_state    <= ECO_IDLE;
                                end
                                else
                                    eco_state <= ECO_BAD;
                            end
                            ECO_EC: begin
                                if (payload_rx == 8'h4F || payload_rx == 8'h6F) // 'O' o 'o'
                                    eco_state <= ECO_ECO;
                                else if (payload_rx == 8'h0A || payload_rx == 8'h0D) begin
                                    display_data <= WORD_ERR;
                                    eco_state    <= ECO_IDLE;
                                end
                                else
                                    eco_state <= ECO_BAD;
                            end
                            ECO_ECO: begin
                                if (payload_rx == 8'h0D) begin // '\r'
                                    eco_state <= ECO_CR;
                                end
                                else if (payload_rx == 8'h0A) begin
                                    eco_state      <= ECO_IDLE;
                                    read_en        <= 1'b1;
                                    tx_restart_cnt <= 11'd1024;
                                    display_data   <= WORD_ECO;
                                end
                                else
                                    eco_state <= ECO_BAD;
                            end
                            ECO_CR: begin
                                if (payload_rx == 8'h0A) begin
                                    eco_state      <= ECO_IDLE;
                                    read_en        <= 1'b1;
                                    tx_restart_cnt <= 11'd1024;
                                    display_data   <= WORD_ECO;
                                end
                                else begin
                                    display_data <= WORD_ERR;
                                    eco_state    <= ECO_IDLE;
                                end
                            end
                            ECO_BAD: begin
                                if (payload_rx == 8'h0A || payload_rx == 8'h0D) begin
                                    display_data <= WORD_ERR;
                                    eco_state    <= ECO_IDLE;
                                end
                            end
                            default: eco_state <= ECO_IDLE;
                        endcase
                    end
                end
                else if (eco_state != ECO_IDLE) begin
                    if (rx_timeout_cnt < RX_TIMEOUT_CLKS) begin
                        rx_timeout_cnt <= rx_timeout_cnt + 24'd1;
                    end
                    else begin
                        rx_timeout_cnt <= 24'd0;
                        if (eco_state == ECO_ECO || eco_state == ECO_CR) begin
                            read_en        <= 1'b1;
                            tx_restart_cnt <= 11'd1024;
                            display_data   <= WORD_ECO;
                        end
                        else begin
                            display_data <= WORD_ERR;
                        end
                        eco_state <= ECO_IDLE;
                    end
                end
            end
        end
    end

endmodule

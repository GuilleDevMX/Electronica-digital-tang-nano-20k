`timescale 1ns/1ps
module UART_tb;
    // =========================================================================
    // Senales de conexion al Top-Level UART
    // =========================================================================
    reg        clk;
    reg        rst;
    reg        btn_wr;
    reg  [7:0] dip_switch;
    reg        rx;
    wire       tx;
    wire [3:0] an;
    wire [6:0] seg;
    wire       dp;

    // Instancia del Dispositivo Bajo Prueba (DUT)
    UART uut(
        .clk(clk),
        .rst(rst),
        .btn_wr(btn_wr),
        .dip_switch(dip_switch),
        .rx(rx),
        .tx(tx),
        .an(an),
        .seg(seg),
        .dp(dp)
    );

    // =========================================================================
    // Parametros de Tiempo UART (9600 Baudios @ 27 MHz -> nclks = 2812)
    // T_clk = 37.03704 ns | T_bit = 2813 * 37.03704 ns = 104,185.19 ns
    // =========================================================================
    localparam real    BIT_PERIOD_NS = 104185.19;
    localparam integer DEFAULT_LEN   = 57; // Longitud de MSG_DEFAULT
    localparam integer NEW_MSG_LEN   = 5;  // Longitud de "HOLA\n"

    // Mensaje original esperado en Fase 1
    localparam [0:455] EXP_DEFAULT_MSG = {
        8'h47, 8'h75, 8'h69, 8'h6C, 8'h6C, 8'h65, 8'h72, 8'h6D, 8'h6F, 8'h20,
        8'h5A, 8'h61, 8'h6C, 8'h61, 8'h70, 8'h61, 8'h2C, 8'h20, 8'h50, 8'h72,
        8'h61, 8'h63, 8'h74, 8'h69, 8'h63, 8'h61, 8'h20, 8'h38, 8'h20, 8'h2D,
        8'h20, 8'h43, 8'h6F, 8'h6D, 8'h75, 8'h6E, 8'h69, 8'h63, 8'h61, 8'h63,
        8'h69, 8'h6F, 8'h6E, 8'h20, 8'h55, 8'h41, 8'h52, 8'h54, 8'h20, 8'h2D,
        8'h20, 8'h48, 8'h43, 8'h2D, 8'h30, 8'h35, 8'h0A
    };

    // Nuevo mensaje grabado por RX y verificado con comando ECO en Fase 4 ("HOLA\n")
    localparam [0:39] EXP_NEW_MSG = {
        8'h48, 8'h4F, 8'h4C, 8'h41, 8'h0A
    };

    // =========================================================================
    // Bins de Cobertura Funcional (Functional Coverage)
    // =========================================================================
    // 1. Cobertura de Reset y Detectores de Flanco (4 bins)
    // [0]: rst=1, [1]: rst=0, [2]: btn_wr_trig, [3]: rx_byte_ready
    reg [3:0]  cov_ctrl_events   = 4'b0000;

    // 2. Cobertura de Estados del Contador TX (0..10 -> 11 bins)
    reg [10:0] cov_tx_cnt_states = 11'b0;

    // 3. Cobertura de Estados del Contador RX (0..9 -> 10 bins)
    reg [9:0]  cov_rx_cnt_states = 10'b0;

    // 4. Cobertura de Direcciones Leidas del Mensaje Inicial (0..57 -> 58 bins)
    reg [57:0] cov_tx_addr       = 58'b0;

    // 5. Cobertura de Operaciones de Memoria (4 bins)
    // [0]: rst restore, [1]: read_en, [2]: clear_msg, [3]: write_pulse
    reg [3:0]  cov_mem_ops       = 4'b0000;

    // 6. Cobertura de Estados de la FSM ECO (0..5 -> 6 bins)
    // ECO_IDLE(0), ECO_E(1), ECO_EC(2), ECO_ECO(3), ECO_CR(4), ECO_BAD(5)
    reg [5:0]  cov_eco_states    = 6'b000000;

    // 7. Cobertura de Palabras en Displays 7 Segmentos (6 bins)
    // [0]: "tX  "(1200), [1]: "IdLE"(3456), [2]: "rEC "(7680),
    // [3]: "PASS"(9ABB), [4]: "ECo "(68C0), [5]: "Err "(6770)
    reg [5:0]  cov_display_words = 6'b000000;

    // 8. Cobertura del Multiplexor de Displays y Punto Decimal (6 bins)
    // [0..3]: an=0001, 0010, 0100, 1000 | [4]: an=0000 (dead-time) | [5]: dp=1
    reg [5:0]  cov_mux_an_dp     = 6'b000000;

    // 9. Cobertura de Protocolo UART 8N1 (6 bins)
    // [0]: Start bit TX=0, [1]: Stop bit TX=1, [2]: Toggle TX,
    // [3]: Toggle RX,      [4]: Trama RX valida (rx_error=0), [5]: Error de trama (rx_error=1)
    reg [5:0]  cov_uart_proto    = 6'b000000;

    // Contadores del Scoreboard y porcentaje de cobertura en tiempo real
    integer tx_chars_checked   = 0;
    integer tx_pass_count      = 0;
    integer tx_error_count     = 0;
    integer phase              = 1; // 1: Mensaje original, 4: Mensaje reenviado por ECO
    integer eco_char_idx       = 0;
    real    coverage_total_pct = 0.0;

    // Variables auxiliares para el reporte final
    integer i;
    integer hits_ctrl, hits_tx_cnt, hits_rx_cnt, hits_addr;
    integer hits_mem, hits_eco, hits_disp, hits_mux, hits_proto;
    integer total_bins_hit, total_bins_max;
    reg [7:0] exp_byte;
    reg [7:0] tx_captured_byte;

    // =========================================================================
    // Reloj de 27 MHz (T = 37.03704 ns)
    // =========================================================================
    always
        #18.51852 clk = !clk;

    // =========================================================================
    // Tarea para enviar un byte por RX con trama UART 8N1 (o con error de Stop)
    // =========================================================================
    task send_uart_rx_byte(
        input [7:0] data_byte,
        input       stop_bit_val
    );
        integer b;
        begin
            // Bit de Start (0)
            rx = 1'b0;
            #(BIT_PERIOD_NS);
            // 8 Bits de datos (LSB primero)
            for (b = 0; b < 8; b = b + 1) begin
                rx = data_byte[b];
                #(BIT_PERIOD_NS);
            end
            // Bit de Stop (1 normal, 0 para inyectar error de trama)
            rx = stop_bit_val;
            #(BIT_PERIOD_NS);
            // Retorno a reposo (IDLE = 1)
            rx = 1'b1;
            #(BIT_PERIOD_NS);
        end
    endtask

    // =========================================================================
    // Monitores de Cobertura Funcional en Tiempo Real
    // =========================================================================
    always @(posedge clk) begin
        // 1. Eventos de control
        if (rst)                 cov_ctrl_events[0] <= 1'b1;
        if (!rst)                cov_ctrl_events[1] <= 1'b1;
        if (uut.btn_wr_trig_w)   cov_ctrl_events[2] <= 1'b1;
        if (uut.rx_byte_ready_w) cov_ctrl_events[3] <= 1'b1;

        // 2. Estados del contador TX (0..10)
        if (uut.u1.counter <= 6'd10)
            cov_tx_cnt_states[uut.u1.counter] <= 1'b1;

        // 3. Estados del contador RX (0..9)
        if (uut.u5.counter <= 6'd9)
            cov_rx_cnt_states[uut.u5.counter] <= 1'b1;

        // 4. Direcciones del mensaje inicial (0..57)
        if (uut.read_en_w && uut.address_tx_w <= 6'd57)
            cov_tx_addr[uut.address_tx_w] <= 1'b1;

        // 5. Operaciones de memoria
        if (rst)               cov_mem_ops[0] <= 1'b1;
        if (uut.read_en_w)     cov_mem_ops[1] <= 1'b1;
        if (uut.clear_msg_w)   cov_mem_ops[2] <= 1'b1;
        if (uut.write_pulse_w) cov_mem_ops[3] <= 1'b1;

        // 6. Estados de la FSM del comando ECO (0..5)
        if (uut.u9.eco_state <= 3'd5)
            cov_eco_states[uut.u9.eco_state] <= 1'b1;

        // 7. Palabras mostradas en los 4 displays de 7 segmentos
        case (uut.display_data_w)
            16'h1200: cov_display_words[0] <= 1'b1; // "tX  "
            16'h3456: cov_display_words[1] <= 1'b1; // "IdLE"
            16'h7680: cov_display_words[2] <= 1'b1; // "rEC "
            16'h9ABB: cov_display_words[3] <= 1'b1; // "PASS"
            16'h68C0: cov_display_words[4] <= 1'b1; // "ECo "
            16'h6770: cov_display_words[5] <= 1'b1; // "Err "
        endcase

        // 8. Multiplexor de anodos y punto decimal
        case (an)
            4'b0001: cov_mux_an_dp[0] <= 1'b1;
            4'b0010: cov_mux_an_dp[1] <= 1'b1;
            4'b0100: cov_mux_an_dp[2] <= 1'b1;
            4'b1000: cov_mux_an_dp[3] <= 1'b1;
            4'b0000: cov_mux_an_dp[4] <= 1'b1; // Dead-time phase
        endcase
        if (dp) cov_mux_an_dp[5] <= 1'b1;

        // 9. Protocolo UART RX (trama valida y deteccion de framing error)
        if (uut.rx_byte_ready_w && !uut.rx_error_w) cov_uart_proto[4] <= 1'b1;
        if (uut.rx_byte_ready_w &&  uut.rx_error_w) cov_uart_proto[5] <= 1'b1;
    end

    always @(negedge tx) cov_uart_proto[2] = 1'b1;
    always @(negedge rx) cov_uart_proto[3] = 1'b1;

    // =========================================================================
    // Scoreboard de TX: Verifica tramas 8N1 transmitidas en Fase 1 y Fase 4
    // =========================================================================
    always @(posedge uut.delay_w) begin
        #1;
        if (!uut.tx_clear_w && uut.read_en_w) begin
            // En counter == 1, data_w tiene la trama {STOP, payload, START} cargada en u4
            if (uut.u1.counter == 6'd1 && uut.data_w != 10'b1111111111) begin
                if (uut.data_w[0] === 1'b0) cov_uart_proto[0] = 1'b1;
                if (uut.data_w[9] === 1'b1) cov_uart_proto[1] = 1'b1;

                tx_captured_byte = uut.data_w[8:1];

                if (phase == 1 && uut.address_tx_w < DEFAULT_LEN) begin
                    exp_byte = EXP_DEFAULT_MSG[uut.address_tx_w * 8 +: 8];
                    tx_chars_checked = tx_chars_checked + 1;
                    if (tx_captured_byte === exp_byte) begin
                        tx_pass_count = tx_pass_count + 1;
                    end else begin
                        tx_error_count = tx_error_count + 1;
                        $display("[ERROR FASE 1] addr=%0d: Esperado=0x%02h ('%c') | TX=0x%02h ('%c')",
                                 uut.address_tx_w, exp_byte, exp_byte, tx_captured_byte, tx_captured_byte);
                    end
                    coverage_total_pct = (tx_pass_count * 100.0) / (DEFAULT_LEN + NEW_MSG_LEN);
                end
                else if (phase == 4 && eco_char_idx < NEW_MSG_LEN) begin
                    exp_byte = EXP_NEW_MSG[eco_char_idx * 8 +: 8];
                    tx_chars_checked = tx_chars_checked + 1;
                    if (tx_captured_byte === exp_byte) begin
                        tx_pass_count = tx_pass_count + 1;
                    end else begin
                        tx_error_count = tx_error_count + 1;
                        $display("[ERROR FASE 4 ECO] idx=%0d: Esperado=0x%02h ('%c') | TX=0x%02h ('%c')",
                                 eco_char_idx, exp_byte, exp_byte, tx_captured_byte, tx_captured_byte);
                    end
                    eco_char_idx = eco_char_idx + 1;
                    coverage_total_pct = (tx_pass_count * 100.0) / (DEFAULT_LEN + NEW_MSG_LEN);
                end
            end
        end
    end

    // =========================================================================
    // Secuencia Principal de Pruebas (Fases 1 a 4) y Reporte de Coverage
    // =========================================================================
    initial begin
        clk        = 1'b0;
        rst        = 1'b1;
        btn_wr     = 1'b0;
        dip_switch = 8'h00;
        rx         = 1'b1; // Linea RX en IDLE

        // ---------------------------------------------------------------------
        // FASE 1: Reset y Transmision del Mensaje Original (57 caracteres)
        // ---------------------------------------------------------------------
        phase = 1;
        #200;
        rst = 1'b0;

        // Espera a que counter_tx termine de recorrer los 57 caracteres (address_tx_w == 57)
        wait (uut.address_tx_w == 6'd57);
        #(BIT_PERIOD_NS * 2);

        // Acelera los ultimos ciclos del temporizador de 1s para verificar la transicion "tX  " -> "IdLE"
        uut.u9.tx_show_cnt = 25'd2;
        #200;

        // ---------------------------------------------------------------------
        // FASE 2: Modo Escritura (btn_wr) y Grabacion de Nuevo Mensaje "HOLA\n"
        // ---------------------------------------------------------------------
        phase = 2;
        btn_wr = 1'b1;
        #200;
        btn_wr = 1'b0;
        #(BIT_PERIOD_NS);

        send_uart_rx_byte(8'h48, 1'b1); // 'H'
        send_uart_rx_byte(8'h4F, 1'b1); // 'O'
        send_uart_rx_byte(8'h4C, 1'b1); // 'L'
        send_uart_rx_byte(8'h41, 1'b1); // 'A'
        send_uart_rx_byte(8'h0A, 1'b1); // '\n' -> Cierra grabacion y muestra "PASS"
        #(BIT_PERIOD_NS * 2);

        // ---------------------------------------------------------------------
        // FASE 3: Prueba de Comando Invalido ("X\n") y Error de Trama (Stop=0)
        // ---------------------------------------------------------------------
        phase = 3;
        send_uart_rx_byte(8'h58, 1'b1); // 'X' -> Lleva eco_state a ECO_BAD
        send_uart_rx_byte(8'h0A, 1'b1); // '\n' -> Activa palabra "Err " en display
        #(BIT_PERIOD_NS);

        // Inyecta un byte con bit de Stop invalido (0) para cubrir rx_error = 1
        send_uart_rx_byte(8'h45, 1'b0);
        #(BIT_PERIOD_NS * 2);

        // ---------------------------------------------------------------------
        // FASE 4: Comando "ECO\r\n" por RX y Retransmision del Nuevo Mensaje
        // ---------------------------------------------------------------------
        phase = 4;
        eco_char_idx = 0;
        send_uart_rx_byte(8'h45, 1'b1); // 'E' -> ECO_E
        send_uart_rx_byte(8'h43, 1'b1); // 'C' -> ECO_EC
        send_uart_rx_byte(8'h4F, 1'b1); // 'O' -> ECO_ECO
        send_uart_rx_byte(8'h0D, 1'b1); // '\r' -> ECO_CR
        send_uart_rx_byte(8'h0A, 1'b1); // '\n' -> Dispara retransmision TX y muestra "ECo "

        // Espera a que se retransmitan los 5 caracteres de "HOLA\n" por TX
        wait (eco_char_idx == NEW_MSG_LEN);
        #(BIT_PERIOD_NS * 12);

        // ---------------------------------------------------------------------
        // Calculo Final de Cobertura Funcional
        // ---------------------------------------------------------------------
        hits_ctrl = 0;
        hits_mem  = 0;
        for (i = 0; i < 4; i = i + 1) begin
            if (cov_ctrl_events[i]) hits_ctrl = hits_ctrl + 1;
            if (cov_mem_ops[i])     hits_mem  = hits_mem  + 1;
        end

        hits_tx_cnt = 0;
        for (i = 0; i <= 10; i = i + 1)
            if (cov_tx_cnt_states[i]) hits_tx_cnt = hits_tx_cnt + 1;

        hits_rx_cnt = 0;
        for (i = 0; i <= 9; i = i + 1)
            if (cov_rx_cnt_states[i]) hits_rx_cnt = hits_rx_cnt + 1;

        hits_addr = 0;
        for (i = 0; i <= 57; i = i + 1)
            if (cov_tx_addr[i]) hits_addr = hits_addr + 1;

        hits_eco   = 0;
        hits_disp  = 0;
        hits_mux   = 0;
        hits_proto = 0;
        for (i = 0; i < 6; i = i + 1) begin
            if (cov_eco_states[i])    hits_eco   = hits_eco   + 1;
            if (cov_display_words[i]) hits_disp  = hits_disp  + 1;
            if (cov_mux_an_dp[i])     hits_mux   = hits_mux   + 1;
            if (cov_uart_proto[i])    hits_proto = hits_proto + 1;
        end

        total_bins_max = 4 + 11 + 10 + 58 + 4 + 6 + 6 + 6 + 6; // 111 bins funcionales
        total_bins_hit = hits_ctrl + hits_tx_cnt + hits_rx_cnt + hits_addr +
                         hits_mem  + hits_eco    + hits_disp   + hits_mux  + hits_proto;

        coverage_total_pct = (total_bins_hit * 100.0) / total_bins_max;

        $display("\n==========================================================================");
        $display("        REPORTE DE COBERTURA FUNCIONAL (UART TX/RX + FSM + DISPLAY)       ");
        $display("==========================================================================");
        $display(" 1. Eventos de Control y Flancos (rst/btn/rx) : %2d /  4 bins (%6.2f%%)",
                 hits_ctrl, (hits_ctrl * 100.0) / 4.0);
        $display(" 2. Estados Contador TX (0..10)               : %2d / 11 bins (%6.2f%%)",
                 hits_tx_cnt, (hits_tx_cnt * 100.0) / 11.0);
        $display(" 3. Estados Contador RX (0..9)                : %2d / 10 bins (%6.2f%%)",
                 hits_rx_cnt, (hits_rx_cnt * 100.0) / 10.0);
        $display(" 4. Direcciones Mensaje Inicial TX (0..57)    : %2d / 58 bins (%6.2f%%)",
                 hits_addr, (hits_addr * 100.0) / 58.0);
        $display(" 5. Operaciones Memoria (rst/rd/clr/wr)       : %2d /  4 bins (%6.2f%%)",
                 hits_mem, (hits_mem * 100.0) / 4.0);
        $display(" 6. Estados FSM Comando ECO (IDLE..CR, BAD)   : %2d /  6 bins (%6.2f%%)",
                 hits_eco, (hits_eco * 100.0) / 6.0);
        $display(" 7. Palabras Display 7-Seg (tX/IdLE/rEC/PASS/ECo/Err): %2d / 6 bins (%6.2f%%)",
                 hits_disp, (hits_disp * 100.0) / 6.0);
        $display(" 8. Multiplexor Anodos (an[3:0], DeadTime, dp): %2d /  6 bins (%6.2f%%)",
                 hits_mux, (hits_mux * 100.0) / 6.0);
        $display(" 9. Protocolo UART 8N1 y Deteccion Framing Err: %2d /  6 bins (%6.2f%%)",
                 hits_proto, (hits_proto * 100.0) / 6.0);
        $display("--------------------------------------------------------------------------");
        $display(" SCOREBOARD TX (57 Iniciales + 5 ECO) : %0d / %0d correctos | Errores: %0d",
                 tx_pass_count, (DEFAULT_LEN + NEW_MSG_LEN), tx_error_count);
        $display(" COBERTURA FUNCIONAL TOTAL            : %0d / %0d bins (%6.2f%%)",
                 total_bins_hit, total_bins_max, coverage_total_pct);
        $display("==========================================================================\n");

        $stop;
    end
endmodule

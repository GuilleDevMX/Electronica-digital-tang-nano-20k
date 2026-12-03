`timescale 1ns / 1ps
module rampa_tb();
    reg         clk;
    reg         rst;
    reg  [7:0]  dip_switch;
    reg  [159:0] etapa_actual;

    initial clk = 1'b0;
    always begin
        #18.518 clk = 1'b1;
        #18.519 clk = 1'b0; // 37.037
    end

    // =========================================================================
    // 2. Instancias del DUT para variar HALF_PERIOD_COUNTS (Casos 1, 2, 4 y 8)
    // =========================================================================
    // Caso 1: HALF_PERIOD_COUNTS = 1 -> SCK = 6.75 MHz (Instancia principal)
    wire       CS_hpc1, SCK_hpc1, SDI_hpc1, dp_hpc1;
    wire [3:0] an_hpc1;
    wire [6:0] seg_hpc1;
    wire [11:0] dac_hpc1;

    rampa #(
        .SINE_FREQ_HZ(5000),
        .HALF_PERIOD_COUNTS(1)
    ) dut_hpc1 (
        .clk        (clk),
        .rst        (rst),
        .dip_switch (dip_switch),
        .CS         (CS_hpc1),
        .SCK        (SCK_hpc1),
        .SDI        (SDI_hpc1),
        .an         (an_hpc1),
        .seg        (seg_hpc1),
        .dp         (dp_hpc1)
    );

    // Caso 2: HALF_PERIOD_COUNTS = 2 -> SCK = 4.50 MHz
    wire       CS_hpc2, SCK_hpc2, SDI_hpc2, dp_hpc2;
    wire [3:0] an_hpc2;
    wire [6:0] seg_hpc2;
    wire [11:0] dac_hpc2;

    rampa #(
        .SINE_FREQ_HZ(5000),
        .HALF_PERIOD_COUNTS(2)
    ) dut_hpc2 (
        .clk        (clk),
        .rst        (rst),
        .dip_switch (dip_switch),
        .CS         (CS_hpc2),
        .SCK        (SCK_hpc2),
        .SDI        (SDI_hpc2),
        .an         (an_hpc2),
        .seg        (seg_hpc2),
        .dp         (dp_hpc2)
    );

    // Caso 3: HALF_PERIOD_COUNTS = 4 -> SCK = 2.70 MHz
    wire       CS_hpc4, SCK_hpc4, SDI_hpc4, dp_hpc4;
    wire [3:0] an_hpc4;
    wire [6:0] seg_hpc4;
    wire [11:0] dac_hpc4;

    rampa #(
        .SINE_FREQ_HZ(5000),
        .HALF_PERIOD_COUNTS(4)
    ) dut_hpc4 (
        .clk        (clk),
        .rst        (rst),
        .dip_switch (dip_switch),
        .CS         (CS_hpc4),
        .SCK        (SCK_hpc4),
        .SDI        (SDI_hpc4),
        .an         (an_hpc4),
        .seg        (seg_hpc4),
        .dp         (dp_hpc4)
    );

    // Caso 4 (adicional): HALF_PERIOD_COUNTS = 8 -> SCK = 1.50 MHz
    wire       CS_hpc8, SCK_hpc8, SDI_hpc8, dp_hpc8;
    wire [3:0] an_hpc8;
    wire [6:0] seg_hpc8;
    wire [11:0] dac_hpc8;

    rampa #(
        .SINE_FREQ_HZ(5000),
        .HALF_PERIOD_COUNTS(8)
    ) dut_hpc8 (
        .clk        (clk),
        .rst        (rst),
        .dip_switch (dip_switch),
        .CS         (CS_hpc8),
        .SCK        (SCK_hpc8),
        .SDI        (SDI_hpc8),
        .an         (an_hpc8),
        .seg        (seg_hpc8),
        .dp         (dp_hpc8)
    );

    // =========================================================================
    // 3. Sondas SPI para Reconstrucción DAC (12 bits) y Medición de SCK
    // =========================================================================
    sck_dac_probe #(.HPC_PARAM(1)) probe_hpc1 (
        .rst(rst), .CS(CS_hpc1), .SCK(SCK_hpc1), .SDI(SDI_hpc1), .dac_out(dac_hpc1)
    );
    sck_dac_probe #(.HPC_PARAM(2)) probe_hpc2 (
        .rst(rst), .CS(CS_hpc2), .SCK(SCK_hpc2), .SDI(SDI_hpc2), .dac_out(dac_hpc2)
    );
    sck_dac_probe #(.HPC_PARAM(4)) probe_hpc4 (
        .rst(rst), .CS(CS_hpc4), .SCK(SCK_hpc4), .SDI(SDI_hpc4), .dac_out(dac_hpc4)
    );
    sck_dac_probe #(.HPC_PARAM(8)) probe_hpc8 (
        .rst(rst), .CS(CS_hpc8), .SCK(SCK_hpc8), .SDI(SDI_hpc8), .dac_out(dac_hpc8)
    );

    // =========================================================================
    // 4. Rutinas de Prueba
    // =========================================================================

    // Rutina 0: Reset general del sistema
    task automatic_reset;
        begin
            etapa_actual = "RESET_INICIAL";
            rst          = 1'b1;
            dip_switch   = 8'b0_0000_100; // Por defecto: Senoide 12 bits
            #200;
            @(negedge clk);
            rst = 1'b0;
            // Esperar un par de tramas para estabilizar carga inicial de shift_reg
            repeat (2) @(posedge CS_hpc8);
        end
    endtask

    // Tarea auxiliar para aplicar una configuración del dip_switch durante un tiempo dado (us)
    task aplicar_modo(
        input [159:0] nombre_etapa,
        input         wave_bit,
        input [2:0]   res_bits,
        input integer duracion_us
    );
        real t_ns;
        begin
            @(posedge CS_hpc1);
            #300;
            etapa_actual = nombre_etapa;
            dip_switch   = {wave_bit, 4'b0000, res_bits};
            $display("[RUTINA] t=%8.2f us | Modo: %-20s | dip_switch = 8'b%b_%b_%b",
                     $realtime / 1000.0, nombre_etapa, dip_switch[7], dip_switch[6:3], dip_switch[2:0]);
            t_ns = duracion_us * 1000.0;
            #(t_ns);
        end
    endtask

    // Rutina 1: Análisis detallado de frecuencia y forma de onda de SCK (HPC = 1, 2, 4, 8)
    task rutina_analisis_sck;
        begin
            etapa_actual = "ANALISIS_SCK";
            $display("");
            $display("============================================================================================================");
            $display("         ANALISIS DE FORMA Y FRECUENCIA DE SCK VARIANDO HALF_PERIOD_COUNTS (f_clk = 27.000 MHz)             ");
            $display("============================================================================================================");
            $display(" HPC | Div | t_HIGH(ns) | t_LOW(ns) | T_SCK(ns) | f_SCK(MHz) | DutyBurst | Pulsos | CS_L(us) | CS_H(us) | f_s(kHz)");
            $display("-----+-----+------------+-----------+-----------+------------+-----------+--------+----------+----------+---------");
            probe_hpc1.medir_trama_sck;
            probe_hpc2.medir_trama_sck;
            probe_hpc4.medir_trama_sck;
            probe_hpc8.medir_trama_sck;
            $display("============================================================================================================");
            $display(" Nota: SCK opera en modo rafaga (SPI Modo 0, CPOL=0): oscila al 50%% durante los 16 bits (CS=0)");
            $display("       y permanece en '0' durante 5 periodos de reloj de guarda (CS=1 -> Duty promedio global = 38.10%%).");
            $display("============================================================================================================");
            $display("");
        end
    endtask

    // Rutina 2: Forma de onda Senoidal (dip_switch[7] = 0) y variaciones de resolución
    task rutina_senoide;
        begin
            $display("--- INICIANDO RUTINA DE SENOIDE (5 kHz) Y VARIACIONES DE DIP_SWITCH ---");
            // Variaciones principales One-Hot (600 us = 3 periodos completos de 5 kHz c/u)
            aplicar_modo("SENO_08b_001", 1'b0, 3'b001, 600); // 8 escalones por ciclo ("S.08b")
            aplicar_modo("SENO_10b_010", 1'b0, 3'b010, 600); // 16 escalones por ciclo ("S.10b")
            aplicar_modo("SENO_12b_100", 1'b0, 3'b100, 600); // 256 muestras suaves ("S.12b")

            // Variaciones complementarias (One-Hot invertido y casos default, 400 us = 2 periodos c/u)
            aplicar_modo("SENO_08b_110", 1'b0, 3'b110, 400); // Equivalente 8 bits
            aplicar_modo("SENO_10b_101", 1'b0, 3'b101, 400); // Equivalente 10 bits
            aplicar_modo("SENO_12b_011", 1'b0, 3'b011, 400); // Equivalente 12 bits
            aplicar_modo("SENO_DEF_000", 1'b0, 3'b000, 400); // Default -> 12 bits
            aplicar_modo("SENO_DEF_111", 1'b0, 3'b111, 400); // Default -> 12 bits
        end
    endtask

    // Rutina 3: Forma de onda Rampa (dip_switch[7] = 1) y variaciones de resolución
    task rutina_rampa;
        begin
            $display("");
            $display("--- INICIANDO RUTINA DE RAMPA Y VARIACIONES DE DIP_SWITCH ---");
            // Variaciones principales One-Hot
            aplicar_modo("RAMPA_08b_001", 1'b1, 3'b001, 250);   // Pasos de +400 (0..4000), ~7 ciclos
            aplicar_modo("RAMPA_10b_010", 1'b1, 3'b010, 350);   // Pasos de +200 (0..4000), ~5 ciclos
            aplicar_modo("RAMPA_12b_100", 1'b1, 3'b100, 13500); // Pasos de +1 LSB (0..4095), ciclo completo

            // Variaciones complementarias (One-Hot invertido y casos default)
            aplicar_modo("RAMPA_08b_110", 1'b1, 3'b110, 200);   // Equivalente pasos +400
            aplicar_modo("RAMPA_10b_101", 1'b1, 3'b101, 250);   // Equivalente pasos +200
            aplicar_modo("RAMPA_12b_011", 1'b1, 3'b011, 500);   // Equivalente pasos +1 LSB
            aplicar_modo("RAMPA_DEF_000", 1'b1, 3'b000, 500);   // Default -> pasos +1 LSB
            aplicar_modo("RAMPA_DEF_111", 1'b1, 3'b111, 500);   // Default -> pasos +1 LSB
        end
    endtask

    // =========================================================================
    // 5. Ejecución Secuencial de todas las Rutinas
    // =========================================================================
    initial begin
        $display("Iniciando simulacion de rutinas (Senoide, Rampa, dip_switch y analisis de SCK)...");

        automatic_reset;
        rutina_analisis_sck;
        rutina_senoide;
        rutina_rampa;

        etapa_actual = "FIN_SIMULACION";
        #1000;
        $display("");
        $display("Simulacion finalizada correctamente en t = %0.2f ms.", $realtime / 1000000.0);
        $finish;
    end

endmodule

// =============================================================================
// Módulo Auxiliar de Simulación: Decodificador SPI DAC + Analizador de SCK
// =============================================================================
module sck_dac_probe #(
    parameter integer HPC_PARAM = 1
)(
    input  wire        rst,
    input  wire        CS,
    input  wire        SCK,
    input  wire        SDI,
    output reg  [11:0] dac_out
);
    reg [15:0] shift_rx;
    integer    pulse_count;

    always @(posedge SCK or posedge rst or negedge CS) begin
        if (rst) begin
            shift_rx    <= 16'd0;
            pulse_count <= 0;
        end else if (!CS && SCK) begin
            shift_rx    <= {shift_rx[14:0], SDI};
            pulse_count <= pulse_count + 1;
        end
    end

    always @(negedge CS) begin
        if (!rst) begin
            shift_rx    <= 16'd0;
            pulse_count <= 0;
        end
    end

    always @(posedge CS or posedge rst) begin
        if (rst)
            dac_out <= 12'd0;
        else if (^shift_rx[11:0] !== 1'bx)
            dac_out <= shift_rx[11:0];
    end

    // Tarea para medir tiempos reales de SCK y CS sobre una trama SPI completa
    task medir_trama_sck;
        real    t_cs_fall, t_cs_rise, t_cs_next_fall;
        real    t_r1, t_f1, t_r2;
        real    t_high, t_low, t_per, f_mhz, duty_b;
        real    cs_low_us, cs_high_us, fs_khz;
        integer n_pulses;
        begin
            @(negedge CS);
            t_cs_fall = $realtime;

            @(posedge SCK); t_r1 = $realtime;
            @(negedge SCK); t_f1 = $realtime;
            @(posedge SCK); t_r2 = $realtime;

            @(posedge CS);
            t_cs_rise = $realtime;
            n_pulses  = pulse_count;

            @(negedge CS);
            t_cs_next_fall = $realtime;

            t_high     = t_f1 - t_r1;
            t_low      = t_r2 - t_f1;
            t_per      = t_r2 - t_r1;
            f_mhz      = 1000.0 / t_per;
            duty_b     = (100.0 * t_high) / t_per;
            cs_low_us  = (t_cs_rise - t_cs_fall) / 1000.0;
            cs_high_us = (t_cs_next_fall - t_cs_rise) / 1000.0;
            fs_khz     = 1000000.0 / (t_cs_next_fall - t_cs_fall);

            $display("  %1d  | /%2d |  %8.3f  | %8.3f  | %8.3f  |   %6.3f   |  %5.2f%%   |   %2d   |  %6.3f  |  %6.3f  | %7.3f",
                     HPC_PARAM, 2 * (HPC_PARAM + 1),
                     t_high, t_low, t_per, f_mhz, duty_b,
                     n_pulses, cs_low_us, cs_high_us, fs_khz);
        end
    endtask

endmodule


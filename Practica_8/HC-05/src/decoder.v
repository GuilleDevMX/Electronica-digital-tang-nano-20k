module bcd_to_7seg (
    input wire [3:0] bcd,
    output reg [6:0] seg // seg = {g, f, e, d, c, b, a}
);
    // Diccionario de letras para desplegar palabras de estado TX/RX en 4 displays:
    // "tX  " = 16'h1200
    // "IdLE" = 16'h3456
    // "rEC " = 16'h7680
    // "PASS" = 16'h9ABB
    // "Good" = 16'hDCC4
    // "ECo " = 16'h68C0
    // "Err " = 16'h6770
    always @(*) begin
        case(bcd)
            4'h0: seg = 7'b0000000; // ' ' (Espacio / Apagado)
            4'h1: seg = 7'b1111000; // 't'
            4'h2: seg = 7'b1110110; // 'X' / 'H'
            4'h3: seg = 7'b0000110; // 'I'
            4'h4: seg = 7'b1011110; // 'd'
            4'h5: seg = 7'b0111000; // 'L'
            4'h6: seg = 7'b1111001; // 'E'
            4'h7: seg = 7'b1010000; // 'r'
            4'h8: seg = 7'b0111001; // 'C'
            4'h9: seg = 7'b1110011; // 'P'
            4'hA: seg = 7'b1110111; // 'A'
            4'hB: seg = 7'b1101101; // 'S'
            4'hC: seg = 7'b1011100; // 'o'
            4'hD: seg = 7'b0111101; // 'G'
            4'hE: seg = 7'b1010100; // 'n'
            4'hF: seg = 7'b1000000; // '-'
            default: seg = 7'b0000000;
        endcase
    end
endmodule

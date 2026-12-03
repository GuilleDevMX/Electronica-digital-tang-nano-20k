module cs_control(
    input wire [4:0] spi_c,
    output wire cs,
    output wire reset_shift_reg
);
    assign cs = (spi_c < 5'd16) ? 1'b0 : 1'b1;
    assign reset_shift_reg = (spi_c == 5'd17) ? 1'b0 : 1'b1;
endmodule

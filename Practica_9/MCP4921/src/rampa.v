module rampa #(
    parameter integer SINE_FREQ_HZ       = 5000,
    parameter integer HALF_PERIOD_COUNTS = 1
)(
    input  wire       clk,  
    input  wire       rst,
    input  wire [7:0] dip_switch,
    output wire       CS, 
    output wire       SCK,
    output wire       SDI,
    output wire [3:0] an,    
    output wire [6:0] seg, 
    output wire       dp 
);
    localparam integer FS_HZ = 27000000 / (2 * (HALF_PERIOD_COUNTS + 1) * 21);

    wire [11:0] DD;
    wire [4:0]  spi_w;
    wire        clk_w;
    wire        reset_shiftR_w;
    
    div_freq #(
        .HALF_PERIOD_COUNTS(HALF_PERIOD_COUNTS)
    ) m0 (
        .clk_in(clk),
        .reset(rst),
        .clk_out(clk_w)
    );

    counter_spi m1 (
        .clk(clk_w),
        .reset(rst),
        .spi_c(spi_w)
    );

    clk_control m2 (
        .clk_in(clk_w),
        .count(spi_w),
        .clk_out(SCK)
    );

    cs_control m3 (
        .spi_c(spi_w),
        .cs(CS),
        .reset_shift_reg(reset_shiftR_w)
    );

    sequence m4 (
        .Digital_data(DD),
        .reset(reset_shiftR_w),
        .clk(SCK),
        .SDI_w(SDI)
    );

    counter_data #(
        .FREQ_HZ(SINE_FREQ_HZ),
        .FS_HZ(FS_HZ)
    ) m5 (
        .CLK(CS),
        .reset(rst),
        .res_sel(dip_switch[2:0]),
        .wave_sel(dip_switch[7]),
        .DATA(DD)
    );

    wire [3:0] wave_char = (dip_switch[7] == 1'b1) ? 4'hE : 4'h5;
    reg  [7:0] res_digits;

    always @(*) begin
        case (dip_switch[2:0])
            3'b001, 3'b110: res_digits = {4'h0, 4'h8};
            3'b010, 3'b101: res_digits = {4'h1, 4'h0};
            3'b100, 3'b011: res_digits = {4'h1, 4'h2};
            default:        res_digits = {4'h1, 4'h2};
        endcase
    end

    wire [15:0] display_data_w = {wave_char, res_digits, 4'hB};
    wire [3:0]  dp_w           = 4'b1000;

    display_multiplexer m6 (
        .clk(clk),
        .rst(rst),
        .data(display_data_w),
        .dp_in(dp_w),
        .sel_dig(an),
        .seg(seg),
        .dp(dp)
    );

endmodule

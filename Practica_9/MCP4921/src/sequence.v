module sequence(
    input wire reset,
    input wire clk, 
    input wire [11:0] Digital_data,
    output wire SDI_w
);
    reg [15:0] shift_reg;

    always @(negedge reset or negedge clk) begin
        if (reset == 1'b0) 
            shift_reg <= {4'b0011, Digital_data[11:0]};
        else
            shift_reg <= {shift_reg[14:0], 1'b0};
    end

    assign SDI_w = shift_reg[15];
endmodule

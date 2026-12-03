module counter_spi(clk,reset,spi_c);
    input clk;
    input reset;
    output reg [4:0]spi_c;
    always @(negedge clk,posedge reset) begin
        if(reset==1'b1 || spi_c==5'd20)
            spi_c <= 5'd0;
        else
            spi_c <= spi_c + 1; 
    end
endmodule
module counter_data #(
    parameter integer FREQ_HZ = 5000,
    parameter integer FS_HZ   = 321428
)(
    input  wire        CLK,
    input  wire        reset,
    input  wire [2:0]  res_sel,
    input  wire        wave_sel,
    output wire [11:0] DATA 
);
    localparam [15:0] PHASE_STEP = (FREQ_HZ * 65536) / FS_HZ;

    reg [11:0] ramp_step;
    reg [7:0]  phase_mask;

    always @(*) begin
        case (res_sel)
            3'b001, 3'b110: begin
                ramp_step  = 12'd400;     
                phase_mask = 8'b11100000;
            end
            3'b010, 3'b101: begin
                ramp_step  = 12'd200;    
                phase_mask = 8'b11110000; 
            end
            3'b100, 3'b011: begin
                ramp_step  = 12'd1; 
                phase_mask = 8'b11111111; 
            end
            default: begin
                ramp_step  = 12'd1; 
                phase_mask = 8'b11111111;
            end
        endcase
    end
    reg [15:0] phase_acc;
    reg [11:0] ramp_cnt;

    always @(posedge CLK or posedge reset) begin
        if (reset) begin
            phase_acc <= 16'd0;
            ramp_cnt  <= 12'd0;
        end else begin
            phase_acc <= phase_acc + PHASE_STEP;
            if (ramp_cnt > (12'd4095 - ramp_step))
                ramp_cnt <= 12'd0;
            else
                ramp_cnt <= ramp_cnt + ramp_step;
        end
    end


    //    y[n] = round( 2047.5 + 2047.5 * sin(2 * pi * n / 256) )
    wire [7:0] lut_idx = phase_acc[15:8] & phase_mask;
    reg [11:0] sine_sample;

    always @(*) begin
        case (lut_idx)
            8'd0:   sine_sample = 12'd2048; 8'd1:   sine_sample = 12'd2098; 8'd2:   sine_sample = 12'd2148; 8'd3:   sine_sample = 12'd2198;
            8'd4:   sine_sample = 12'd2248; 8'd5:   sine_sample = 12'd2298; 8'd6:   sine_sample = 12'd2348; 8'd7:   sine_sample = 12'd2398;
            8'd8:   sine_sample = 12'd2447; 8'd9:   sine_sample = 12'd2496; 8'd10:  sine_sample = 12'd2545; 8'd11:  sine_sample = 12'd2594;
            8'd12:  sine_sample = 12'd2642; 8'd13:  sine_sample = 12'd2690; 8'd14:  sine_sample = 12'd2737; 8'd15:  sine_sample = 12'd2784;
            8'd16:  sine_sample = 12'd2831; 8'd17:  sine_sample = 12'd2877; 8'd18:  sine_sample = 12'd2923; 8'd19:  sine_sample = 12'd2968;
            8'd20:  sine_sample = 12'd3013; 8'd21:  sine_sample = 12'd3057; 8'd22:  sine_sample = 12'd3100; 8'd23:  sine_sample = 12'd3143;
            8'd24:  sine_sample = 12'd3185; 8'd25:  sine_sample = 12'd3226; 8'd26:  sine_sample = 12'd3267; 8'd27:  sine_sample = 12'd3307;
            8'd28:  sine_sample = 12'd3346; 8'd29:  sine_sample = 12'd3385; 8'd30:  sine_sample = 12'd3423; 8'd31:  sine_sample = 12'd3459;
            8'd32:  sine_sample = 12'd3495; 8'd33:  sine_sample = 12'd3530; 8'd34:  sine_sample = 12'd3565; 8'd35:  sine_sample = 12'd3598;
            8'd36:  sine_sample = 12'd3630; 8'd37:  sine_sample = 12'd3662; 8'd38:  sine_sample = 12'd3692; 8'd39:  sine_sample = 12'd3722;
            8'd40:  sine_sample = 12'd3750; 8'd41:  sine_sample = 12'd3777; 8'd42:  sine_sample = 12'd3804; 8'd43:  sine_sample = 12'd3829;
            8'd44:  sine_sample = 12'd3853; 8'd45:  sine_sample = 12'd3876; 8'd46:  sine_sample = 12'd3898; 8'd47:  sine_sample = 12'd3919;
            8'd48:  sine_sample = 12'd3939; 8'd49:  sine_sample = 12'd3958; 8'd50:  sine_sample = 12'd3975; 8'd51:  sine_sample = 12'd3992;
            8'd52:  sine_sample = 12'd4007; 8'd53:  sine_sample = 12'd4021; 8'd54:  sine_sample = 12'd4034; 8'd55:  sine_sample = 12'd4045;
            8'd56:  sine_sample = 12'd4056; 8'd57:  sine_sample = 12'd4065; 8'd58:  sine_sample = 12'd4073; 8'd59:  sine_sample = 12'd4080;
            8'd60:  sine_sample = 12'd4085; 8'd61:  sine_sample = 12'd4089; 8'd62:  sine_sample = 12'd4093; 8'd63:  sine_sample = 12'd4094;
            8'd64:  sine_sample = 12'd4095; 8'd65:  sine_sample = 12'd4094; 8'd66:  sine_sample = 12'd4093; 8'd67:  sine_sample = 12'd4089;
            8'd68:  sine_sample = 12'd4085; 8'd69:  sine_sample = 12'd4080; 8'd70:  sine_sample = 12'd4073; 8'd71:  sine_sample = 12'd4065;
            8'd72:  sine_sample = 12'd4056; 8'd73:  sine_sample = 12'd4045; 8'd74:  sine_sample = 12'd4034; 8'd75:  sine_sample = 12'd4021;
            8'd76:  sine_sample = 12'd4007; 8'd77:  sine_sample = 12'd3992; 8'd78:  sine_sample = 12'd3975; 8'd79:  sine_sample = 12'd3958;
            8'd80:  sine_sample = 12'd3939; 8'd81:  sine_sample = 12'd3919; 8'd82:  sine_sample = 12'd3898; 8'd83:  sine_sample = 12'd3876;
            8'd84:  sine_sample = 12'd3853; 8'd85:  sine_sample = 12'd3829; 8'd86:  sine_sample = 12'd3804; 8'd87:  sine_sample = 12'd3777;
            8'd88:  sine_sample = 12'd3750; 8'd89:  sine_sample = 12'd3722; 8'd90:  sine_sample = 12'd3692; 8'd91:  sine_sample = 12'd3662;
            8'd92:  sine_sample = 12'd3630; 8'd93:  sine_sample = 12'd3598; 8'd94:  sine_sample = 12'd3565; 8'd95:  sine_sample = 12'd3530;
            8'd96:  sine_sample = 12'd3495; 8'd97:  sine_sample = 12'd3459; 8'd98:  sine_sample = 12'd3423; 8'd99:  sine_sample = 12'd3385;
            8'd100: sine_sample = 12'd3346; 8'd101: sine_sample = 12'd3307; 8'd102: sine_sample = 12'd3267; 8'd103: sine_sample = 12'd3226;
            8'd104: sine_sample = 12'd3185; 8'd105: sine_sample = 12'd3143; 8'd106: sine_sample = 12'd3100; 8'd107: sine_sample = 12'd3057;
            8'd108: sine_sample = 12'd3013; 8'd109: sine_sample = 12'd2968; 8'd110: sine_sample = 12'd2923; 8'd111: sine_sample = 12'd2877;
            8'd112: sine_sample = 12'd2831; 8'd113: sine_sample = 12'd2784; 8'd114: sine_sample = 12'd2737; 8'd115: sine_sample = 12'd2690;
            8'd116: sine_sample = 12'd2642; 8'd117: sine_sample = 12'd2594; 8'd118: sine_sample = 12'd2545; 8'd119: sine_sample = 12'd2496;
            8'd120: sine_sample = 12'd2447; 8'd121: sine_sample = 12'd2398; 8'd122: sine_sample = 12'd2348; 8'd123: sine_sample = 12'd2298;
            8'd124: sine_sample = 12'd2248; 8'd125: sine_sample = 12'd2198; 8'd126: sine_sample = 12'd2148; 8'd127: sine_sample = 12'd2098;
            8'd128: sine_sample = 12'd2048; 8'd129: sine_sample = 12'd1997; 8'd130: sine_sample = 12'd1947; 8'd131: sine_sample = 12'd1897;
            8'd132: sine_sample = 12'd1847; 8'd133: sine_sample = 12'd1797; 8'd134: sine_sample = 12'd1747; 8'd135: sine_sample = 12'd1697;
            8'd136: sine_sample = 12'd1648; 8'd137: sine_sample = 12'd1599; 8'd138: sine_sample = 12'd1550; 8'd139: sine_sample = 12'd1501;
            8'd140: sine_sample = 12'd1453; 8'd141: sine_sample = 12'd1405; 8'd142: sine_sample = 12'd1358; 8'd143: sine_sample = 12'd1311;
            8'd144: sine_sample = 12'd1264; 8'd145: sine_sample = 12'd1218; 8'd146: sine_sample = 12'd1172; 8'd147: sine_sample = 12'd1127;
            8'd148: sine_sample = 12'd1082; 8'd149: sine_sample = 12'd1038; 8'd150: sine_sample = 12'd995;  8'd151: sine_sample = 12'd952;
            8'd152: sine_sample = 12'd910;  8'd153: sine_sample = 12'd869;  8'd154: sine_sample = 12'd828;  8'd155: sine_sample = 12'd788;
            8'd156: sine_sample = 12'd749;  8'd157: sine_sample = 12'd710;  8'd158: sine_sample = 12'd672;  8'd159: sine_sample = 12'd636;
            8'd160: sine_sample = 12'd600;  8'd161: sine_sample = 12'd565;  8'd162: sine_sample = 12'd530;  8'd163: sine_sample = 12'd497;
            8'd164: sine_sample = 12'd465;  8'd165: sine_sample = 12'd433;  8'd166: sine_sample = 12'd403;  8'd167: sine_sample = 12'd373;
            8'd168: sine_sample = 12'd345;  8'd169: sine_sample = 12'd318;  8'd170: sine_sample = 12'd291;  8'd171: sine_sample = 12'd266;
            8'd172: sine_sample = 12'd242;  8'd173: sine_sample = 12'd219;  8'd174: sine_sample = 12'd197;  8'd175: sine_sample = 12'd176;
            8'd176: sine_sample = 12'd156;  8'd177: sine_sample = 12'd137;  8'd178: sine_sample = 12'd120;  8'd179: sine_sample = 12'd103;
            8'd180: sine_sample = 12'd88;   8'd181: sine_sample = 12'd74;   8'd182: sine_sample = 12'd61;   8'd183: sine_sample = 12'd50;
            8'd184: sine_sample = 12'd39;   8'd185: sine_sample = 12'd30;   8'd186: sine_sample = 12'd22;   8'd187: sine_sample = 12'd15;
            8'd188: sine_sample = 12'd10;   8'd189: sine_sample = 12'd6;    8'd190: sine_sample = 12'd2;    8'd191: sine_sample = 12'd1;
            8'd192: sine_sample = 12'd0;    8'd193: sine_sample = 12'd1;    8'd194: sine_sample = 12'd2;    8'd195: sine_sample = 12'd6;
            8'd196: sine_sample = 12'd10;   8'd197: sine_sample = 12'd15;   8'd198: sine_sample = 12'd22;   8'd199: sine_sample = 12'd30;
            8'd200: sine_sample = 12'd39;   8'd201: sine_sample = 12'd50;   8'd202: sine_sample = 12'd61;   8'd203: sine_sample = 12'd74;
            8'd204: sine_sample = 12'd88;   8'd205: sine_sample = 12'd103;  8'd206: sine_sample = 12'd120;  8'd207: sine_sample = 12'd137;
            8'd208: sine_sample = 12'd156;  8'd209: sine_sample = 12'd176;  8'd210: sine_sample = 12'd197;  8'd211: sine_sample = 12'd219;
            8'd212: sine_sample = 12'd242;  8'd213: sine_sample = 12'd266;  8'd214: sine_sample = 12'd291;  8'd215: sine_sample = 12'd318;
            8'd216: sine_sample = 12'd345;  8'd217: sine_sample = 12'd373;  8'd218: sine_sample = 12'd403;  8'd219: sine_sample = 12'd433;
            8'd220: sine_sample = 12'd465;  8'd221: sine_sample = 12'd497;  8'd222: sine_sample = 12'd530;  8'd223: sine_sample = 12'd565;
            8'd224: sine_sample = 12'd600;  8'd225: sine_sample = 12'd636;  8'd226: sine_sample = 12'd672;  8'd227: sine_sample = 12'd710;
            8'd228: sine_sample = 12'd749;  8'd229: sine_sample = 12'd788;  8'd230: sine_sample = 12'd828;  8'd231: sine_sample = 12'd869;
            8'd232: sine_sample = 12'd910;  8'd233: sine_sample = 12'd952;  8'd234: sine_sample = 12'd995;  8'd235: sine_sample = 12'd1038;
            8'd236: sine_sample = 12'd1082; 8'd237: sine_sample = 12'd1127; 8'd238: sine_sample = 12'd1172; 8'd239: sine_sample = 12'd1218;
            8'd240: sine_sample = 12'd1264; 8'd241: sine_sample = 12'd1311; 8'd242: sine_sample = 12'd1358; 8'd243: sine_sample = 12'd1405;
            8'd244: sine_sample = 12'd1453; 8'd245: sine_sample = 12'd1501; 8'd246: sine_sample = 12'd1550; 8'd247: sine_sample = 12'd1599;
            8'd248: sine_sample = 12'd1648; 8'd249: sine_sample = 12'd1697; 8'd250: sine_sample = 12'd1747; 8'd251: sine_sample = 12'd1797;
            8'd252: sine_sample = 12'd1847; 8'd253: sine_sample = 12'd1897; 8'd254: sine_sample = 12'd1947; 8'd255: sine_sample = 12'd1997;
        endcase
    end
    assign DATA = (wave_sel == 1'b1) ? ramp_cnt : sine_sample;

endmodule

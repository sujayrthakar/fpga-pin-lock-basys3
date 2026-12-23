`timescale 1ns / 1ps

module pin_lock #(
    // Change these three nibbles to set your secret PIN
    parameter [3:0] SECRET_D2 = 4'd7,  // hundreds digit
    parameter [3:0] SECRET_D1 = 4'd3,  // tens digit
    parameter [3:0] SECRET_D0 = 4'd5   // units digit
)(
    input         clk,   // 100 MHz board clock
    input         btnC,  // ENTER button
    input         btnR,  // RESET button
    input  [11:0] sw,    // SW[11:0] = digit2 | digit1 | digit0
    output [6:0]  seg,   // 7-segment cathodes (active-low)
    output [3:0]  an,    // anode enables (active-low)
    output        dp     // decimal point (always off)
);
    assign dp = 1'b1;

    // 1. Clock dividers
    reg [26:0] clk_div = 0;
    always @(posedge clk) clk_div <= clk_div + 1;
    wire clk_1k = clk_div[16];  // ~763 Hz, display mux
    wire clk_1s = clk_div[26];  // ~0.745 Hz, FAIL timer

    // 2. Button debounce
    wire enter_pulse, reset_pulse;
    debounce db_enter (.clk(clk), .btn_in(btnC), .btn_pulse(enter_pulse));
    debounce db_reset (.clk(clk), .btn_in(btnR), .btn_pulse(reset_pulse));

    // 3. FSM states
    localparam [2:0]
        S_IDLE = 3'd0,
        S_PASS = 3'd1,
        S_FAIL = 3'd2,
        S_LOCK = 3'd3;

    reg [2:0] state     = S_IDLE;
    reg [1:0] try_count = 2'd0;  // locks at 3
    reg [1:0] hold_cnt  = 0;
    reg       prev_1s   = 0;
    wire      tick_1s;

    always @(posedge clk) prev_1s <= clk_1s;
    assign tick_1s = (clk_1s & ~prev_1s);  // rising edge

    // 4. PIN compare
    wire pin_ok = (sw[11:8] == SECRET_D2) &&
                  (sw[7:4]  == SECRET_D1) &&
                  (sw[3:0]  == SECRET_D0);

    // 5. FSM
    always @(posedge clk) begin
        if (reset_pulse) begin
            state     <= S_IDLE;
            try_count <= 0;
            hold_cnt  <= 0;
        end else begin
            case (state)
                S_IDLE: begin
                    if (enter_pulse) begin
                        if (pin_ok) begin
                            state     <= S_PASS;
                            try_count <= 0;
                        end else begin
                            state    <= S_FAIL;
                            hold_cnt <= 0;
                            if (try_count == 2'd2)
                                try_count <= 2'd3;
                            else
                                try_count <= try_count + 1;
                        end
                    end
                end
                S_PASS: begin
                    // stay until reset
                end
                S_FAIL: begin
                    if (tick_1s) begin
                        hold_cnt <= hold_cnt + 1;
                        if (hold_cnt == 2'd1) begin
                            if (try_count == 2'd3)
                                state <= S_LOCK;
                            else
                                state <= S_IDLE;
                            hold_cnt <= 0;
                        end
                    end
                end
                S_LOCK: begin
                    // stay locked until reset
                end
                default: state <= S_IDLE;
            endcase
        end
    end

    // 6. Characters
    localparam [3:0]
        C_0 = 4'd0,  C_1 = 4'd1,  C_2 = 4'd2,  C_3 = 4'd3,
        C_4 = 4'd4,  C_5 = 4'd5,  C_6 = 4'd6,  C_7 = 4'd7,
        C_8 = 4'd8,  C_9 = 4'd9,
        C_A = 4'd10, C_C = 4'd11, C_F = 4'd12,
        C_I = 4'd13, C_K = 4'd14, C_L = 4'd15,
        C_O = 4'd16, C_P = 4'd17, C_S = 4'd18;

    // [3] = leftmost, [0] = rightmost
    reg [3:0] disp [0:3];

    always @(*) begin
        case (state)
            S_PASS: begin
                disp[3] = C_P; disp[2] = C_A;
                disp[1] = C_S; disp[0] = C_S;
            end
            S_FAIL: begin
                disp[3] = C_F; disp[2] = C_A;
                disp[1] = C_I; disp[0] = C_L;
            end
            S_LOCK: begin
                disp[3] = C_L; disp[2] = C_O;
                disp[1] = C_C; disp[0] = C_K;
            end
            default: begin
                disp[3] = C_0; disp[2] = C_0;
                disp[1] = C_0; disp[0] = C_0;
            end
        endcase
    end

    // 7. Display multiplexer
    reg [1:0] mux_sel = 0;
    always @(posedge clk_1k) mux_sel <= mux_sel + 1;

    reg [3:0] cur_char;
    reg [3:0] an_reg;

    always @(*) begin
        case (mux_sel)
            2'd0: begin cur_char = disp[0]; an_reg = 4'b1110; end
            2'd1: begin cur_char = disp[1]; an_reg = 4'b1101; end
            2'd2: begin cur_char = disp[2]; an_reg = 4'b1011; end
            2'd3: begin cur_char = disp[3]; an_reg = 4'b0111; end
        endcase
    end
    assign an = an_reg;

    // 8. Segment ROM
    reg [6:0] seg_reg;

    always @(*) begin
        case (cur_char)
            C_0: seg_reg = 7'b0000001;
            C_1: seg_reg = 7'b1001111;
            C_2: seg_reg = 7'b0010010;
            C_3: seg_reg = 7'b0000110;
            C_4: seg_reg = 7'b1001100;
            C_5: seg_reg = 7'b0100100;
            C_6: seg_reg = 7'b0100000;
            C_7: seg_reg = 7'b0001111;
            C_8: seg_reg = 7'b0000000;
            C_9: seg_reg = 7'b0000100;
            C_A: seg_reg = 7'b0001000;
            C_C: seg_reg = 7'b0110001;
            C_F: seg_reg = 7'b0111000;
            C_I: seg_reg = 7'b1111001;
            C_K: seg_reg = 7'b1001000;
            C_L: seg_reg = 7'b1110001;
            C_O: seg_reg = 7'b0000001;
            C_P: seg_reg = 7'b0011000;
            C_S: seg_reg = 7'b0100100;
            default: seg_reg = 7'b1111111;
        endcase
    end
    assign seg = seg_reg;
endmodule

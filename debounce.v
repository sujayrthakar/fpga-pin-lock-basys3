`timescale 1ns / 1ps

// Two-flip-flop synchroniser, ~10 ms stability filter, one-clock pulse on press
module debounce (
    input      clk,
    input      btn_in,
    output reg btn_pulse = 0
);
    reg        sync0 = 0, sync1 = 0, stable = 0;
    reg [19:0] count = 0;

    always @(posedge clk) begin
        sync0     <= btn_in;
        sync1     <= sync0;
        btn_pulse <= 0;
        if (sync1 == stable)
            count <= 0;
        else begin
            count <= count + 1;
            if (&count) begin
                stable    <= sync1;
                btn_pulse <= sync1;
            end
        end
    end
endmodule

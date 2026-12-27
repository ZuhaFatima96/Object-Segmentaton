`timescale 1ns / 1ps

module rgb_segment #(
    parameter R_MIN = 160,
    parameter R_MAX = 255,
    parameter G_MIN = 150,
    parameter G_MAX = 255,
    parameter B_MIN = 120,
    parameter B_MAX = 230
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        in_valid,
    input  wire [23:0] in_rgb,
    output reg         out_valid,
    output reg         out_bin
);

    wire [7:0] red   = in_rgb[23:16];
    wire [7:0] green = in_rgb[15:8];
    wire [7:0] blue  = in_rgb[7:0];

    wire red_ok   = (red   >= R_MIN) && (red   <= R_MAX);
    wire green_ok = (green >= G_MIN) && (green <= G_MAX);
    wire blue_ok  = (blue  >= B_MIN) && (blue  <= B_MAX);

    always @(posedge clk) begin
        if (!rst_n) begin
            out_valid <= 0;
            out_bin   <= 0;
        end
        else begin
            out_valid <= in_valid;
            out_bin   <= red_ok && green_ok && blue_ok;
        end
    end

endmodule

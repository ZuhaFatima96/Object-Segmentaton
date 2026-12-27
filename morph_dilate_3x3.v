`timescale 1ns / 1ps

module morph_dilate_3x3 (
    input  wire clk,
    input  wire rst_n,
    input  wire in_valid,
    input  wire p00, p01, p02,
    input  wire p10, p11, p12,
    input  wire p20, p21, p22,
    output reg  out_valid,
    output reg  out_bit
);

    wire any_rice = p00 | p01 | p02 |
                    p10 | p11 | p12 |
                    p20 | p21 | p22;

    always @(posedge clk) begin
        if (!rst_n) begin
            out_valid <= 0;
            out_bit   <= 0;
        end
        else begin
            out_valid <= in_valid;
            out_bit   <= any_rice;
        end
    end

endmodule

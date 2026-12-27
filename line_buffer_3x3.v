`timescale 1ns / 1ps

module line_buffer_3x3 #(
    parameter WIDTH = 128
)(
    input  wire clk,
    input  wire rst_n,
    input  wire in_valid,
    input  wire in_bit,
    output reg  out_valid,
    output wire p00, p01, p02,
    output wire p10, p11, p12,
    output wire p20, p21, p22
);

    reg [WIDTH-1:0] row1;
    reg [WIDTH-1:0] row2;

    reg [2:0] top;
    reg [2:0] middle;
    reg [2:0] bottom;

    always @(posedge clk) begin
        if (in_valid) begin
            row1 <= {row1[WIDTH-2:0], in_bit};
            row2 <= {row2[WIDTH-2:0], row1[WIDTH-1]};

            top    <= {row2[WIDTH-1], top[2:1]};
            middle <= {row1[WIDTH-1], middle[2:1]};
            bottom <= {in_bit, bottom[2:1]};
        end
    end

    reg [7:0] count;
    reg [6:0] center_x;
    reg       first_row;

    wire ready = (count == WIDTH + 1);

    always @(posedge clk) begin
        if (!rst_n) begin
            count     <= 0;
            out_valid <= 0;
            center_x  <= 0;
            first_row <= 1;
        end
        else begin
            out_valid <= in_valid && ready;

            if (in_valid && !ready)
                count <= count + 1;

            if (out_valid) begin
                if (center_x == WIDTH-1) begin
                    center_x  <= 0;
                    first_row <= 0;
                end
                else
                    center_x <= center_x + 1;
            end
        end
    end

    wire has_left  = (center_x != 0);
    wire has_right = (center_x != WIDTH-1);
    wire has_top   = !first_row;

    assign p00 = top[0]    && has_top && has_left;
    assign p01 = top[1]    && has_top;
    assign p02 = top[2]    && has_top && has_right;
    assign p10 = middle[0] && has_left;
    assign p11 = middle[1];
    assign p12 = middle[2] && has_right;
    assign p20 = bottom[0] && has_left;
    assign p21 = bottom[1];
    assign p22 = bottom[2] && has_right;

endmodule

`timescale 1ns / 1ps

module seg_accel_top #(
    parameter INIT_FILE = "D:/project2/data/input_rice.hex"
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    output reg         done,
    input  wire [13:0] rd_addr,
    output wire [7:0]  rd_data,
    output wire [4:0]  obj_count,
    input  wire [4:0]  bbox_rd_id,
    output wire [27:0] bbox_out
);

    localparam WIDTH  = 128;
    localparam HEIGHT = 128;
    localparam PIXELS = WIDTH * HEIGHT;
    localparam FLUSH  = 2 * (WIDTH + 1);

    localparam IDLE   = 2'd0;
    localparam CLEAR  = 2'd1;
    localparam RUN    = 2'd2;
    localparam FINISH = 2'd3;

    reg [1:0]  state;
    reg [14:0] in_count;
    reg [13:0] out_count;

    wire sending    = (state == RUN) && (in_count < PIXELS + FLUSH);
    wire pipe_rst_n = rst_n && (state != CLEAR);

    wire dilate_valid;
    wire dilate_bit;

    always @(posedge clk) begin
        if (!rst_n) begin
            state     <= IDLE;
            done      <= 0;
            in_count  <= 0;
            out_count <= 0;
        end
        else begin
            case (state)
                IDLE: begin
                    if (start) begin
                        done  <= 0;
                        state <= CLEAR;
                    end
                end

                CLEAR: begin
                    in_count  <= 0;
                    out_count <= 0;
                    state     <= RUN;
                end

                RUN: begin
                    if (sending)
                        in_count <= in_count + 1;

                    if (dilate_valid) begin
                        out_count <= out_count + 1;
                        if (out_count == PIXELS - 1)
                            state <= FINISH;
                    end
                end

                FINISH: begin
                    done  <= 1;
                    state <= IDLE;
                end
            endcase
        end
    end

    wire [23:0] bram_rgb;

    bram_image #(.DATA_WIDTH(24), .INIT_FILE(INIT_FILE)) input_bram (
        .clk(clk), .we(1'b0), .addr(in_count[13:0]), .din(24'd0), .dout(bram_rgb)
    );

    reg pixel_valid;
    reg from_image;

    always @(posedge clk) begin
        if (!pipe_rst_n) begin
            pixel_valid <= 0;
            from_image  <= 0;
        end
        else begin
            pixel_valid <= sending;
            from_image  <= (in_count < PIXELS);
        end
    end

    wire [23:0] pixel_rgb = from_image ? bram_rgb : 24'd0;

    wire seg_valid, seg_bit;

    rgb_segment segment (
        .clk(clk), .rst_n(pipe_rst_n),
        .in_valid(pixel_valid), .in_rgb(pixel_rgb),
        .out_valid(seg_valid), .out_bin(seg_bit)
    );

    wire e_valid, e00, e01, e02, e10, e11, e12, e20, e21, e22;
    wire erode_valid, erode_bit;

    line_buffer_3x3 erode_window (
        .clk(clk), .rst_n(pipe_rst_n),
        .in_valid(seg_valid), .in_bit(seg_bit),
        .out_valid(e_valid),
        .p00(e00), .p01(e01), .p02(e02),
        .p10(e10), .p11(e11), .p12(e12),
        .p20(e20), .p21(e21), .p22(e22)
    );

    morph_erode_3x3 erode (
        .clk(clk), .rst_n(pipe_rst_n),
        .in_valid(e_valid),
        .p00(e00), .p01(e01), .p02(e02),
        .p10(e10), .p11(e11), .p12(e12),
        .p20(e20), .p21(e21), .p22(e22),
        .out_valid(erode_valid), .out_bit(erode_bit)
    );

    wire d_valid, d00, d01, d02, d10, d11, d12, d20, d21, d22;

    line_buffer_3x3 dilate_window (
        .clk(clk), .rst_n(pipe_rst_n),
        .in_valid(erode_valid), .in_bit(erode_bit),
        .out_valid(d_valid),
        .p00(d00), .p01(d01), .p02(d02),
        .p10(d10), .p11(d11), .p12(d12),
        .p20(d20), .p21(d21), .p22(d22)
    );

    morph_dilate_3x3 dilate (
        .clk(clk), .rst_n(pipe_rst_n),
        .in_valid(d_valid),
        .p00(d00), .p01(d01), .p02(d02),
        .p10(d10), .p11(d11), .p12(d12),
        .p20(d20), .p21(d21), .p22(d22),
        .out_valid(dilate_valid), .out_bit(dilate_bit)
    );

    wire [6:0] out_x = out_count[6:0];
    wire [6:0] out_y = out_count[13:7];

    object_bbox_tracker tracker (
        .clk(clk), .rst_n(pipe_rst_n),
        .in_valid(dilate_valid), .in_bit(dilate_bit),
        .x(out_x), .y(out_y),
        .obj_count(obj_count),
        .bbox_rd_id(bbox_rd_id), .bbox_out(bbox_out)
    );

    bram_image #(.DATA_WIDTH(8)) output_bram (
        .clk(clk), .we(dilate_valid),
        .addr(dilate_valid ? out_count : rd_addr),
        .din(dilate_bit ? 8'hFF : 8'h00),
        .dout(rd_data)
    );

endmodule

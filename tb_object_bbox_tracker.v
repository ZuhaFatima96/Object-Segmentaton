`timescale 1ns / 1ps

module tb_object_bbox_tracker;

    parameter MASK_FILE = "D:/project2/data/py_final_mask.hex";

    reg clk   = 0;
    reg rst_n = 0;

    reg  [13:0] addr = 0;
    wire [7:0]  pixel;

    reg        in_valid = 0;
    reg        in_bit   = 0;
    reg  [6:0] x = 0;
    reg  [6:0] y = 0;
    wire [4:0] obj_count;

    reg  [4:0]  bbox_rd_id = 0;
    wire [27:0] bbox_out;

    wire [6:0] xmin = bbox_out[27:21];
    wire [6:0] ymin = bbox_out[20:14];
    wire [6:0] xmax = bbox_out[13:7];
    wire [6:0] ymax = bbox_out[6:0];

    integer i;

    bram_image #(.DATA_WIDTH(8), .INIT_FILE(MASK_FILE)) mask (
        .clk(clk), .we(1'b0), .addr(addr), .din(8'd0), .dout(pixel)
    );

    object_bbox_tracker tracker (
        .clk(clk), .rst_n(rst_n),
        .in_valid(in_valid), .in_bit(in_bit), .x(x), .y(y),
        .obj_count(obj_count),
        .bbox_rd_id(bbox_rd_id), .bbox_out(bbox_out)
    );

    always #5 clk = ~clk;

    initial begin
        repeat (3) @(negedge clk);
        rst_n = 1;

        for (i = 0; i < 16384; i = i + 1) begin
            addr = i;
            @(negedge clk);
            in_valid = 1;
            in_bit   = (pixel == 8'hFF);
            x        = i % 128;
            y        = i / 128;
        end

        @(negedge clk);
        in_valid = 0;
        @(negedge clk);

        for (i = 1; i <= obj_count; i = i + 1) begin
            bbox_rd_id = i;
            @(negedge clk);
        end

        $finish;
    end

endmodule

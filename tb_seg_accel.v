`timescale 1ns / 1ps

module tb_seg_accel;

    parameter DATA_DIR = "D:/project2/data/";

    reg  clk   = 0;
    reg  rst_n = 0;
    reg  start = 0;
    wire done;

    reg  [13:0] rd_addr = 0;
    wire [7:0]  rd_data;
    wire [4:0]  obj_count;

    reg  [4:0]  bbox_rd_id = 0;
    wire [27:0] bbox_out;

    wire [6:0] xmin = bbox_out[27:21];
    wire [6:0] ymin = bbox_out[20:14];
    wire [6:0] xmax = bbox_out[13:7];
    wire [6:0] ymax = bbox_out[6:0];

    integer i, mask_file, box_file;

    seg_accel_top #(.INIT_FILE({DATA_DIR, "input_rice.hex"})) accel (
        .clk(clk), .rst_n(rst_n),
        .start(start), .done(done),
        .rd_addr(rd_addr), .rd_data(rd_data),
        .obj_count(obj_count),
        .bbox_rd_id(bbox_rd_id), .bbox_out(bbox_out)
    );

    always #5 clk = ~clk;

    initial begin
        repeat (3) @(negedge clk);
        rst_n = 1;

        @(negedge clk);
        start = 1;
        @(negedge clk);
        start = 0;

        wait (done);
        @(negedge clk);

        mask_file = $fopen({DATA_DIR, "rtl_final_mask.hex"}, "w");
        for (i = 0; i < 16384; i = i + 1) begin
            rd_addr = i;
            @(negedge clk);
            $fdisplay(mask_file, "%02x", rd_data);
        end
        $fclose(mask_file);

        box_file = $fopen({DATA_DIR, "rtl_bboxes.txt"}, "w");
        $fdisplay(box_file, "%0d", obj_count);
        for (i = 1; i <= obj_count; i = i + 1) begin
            bbox_rd_id = i;
            @(negedge clk);
            $fdisplay(box_file, "%0d %0d %0d %0d %0d", i, xmin, ymin, xmax, ymax);
        end
        $fclose(box_file);

        $finish;
    end

endmodule

`timescale 1ns / 1ps

module object_bbox_tracker #(
    parameter WIDTH       = 128,
    parameter HEIGHT      = 128,
    parameter MAX_OBJECTS = 31
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        in_valid,
    input  wire        in_bit,
    input  wire [6:0]  x,
    input  wire [6:0]  y,
    output reg  [4:0]  obj_count,
    input  wire [4:0]  bbox_rd_id,
    output wire [27:0] bbox_out
);

    integer i, j;

    reg  [4:0] label_row [0:WIDTH-1];
    reg  [4:0] left_label;
    wire [4:0] top_label = label_row[WIDTH-1];

    wire new_object  = in_bit && (top_label == 0) && (left_label == 0) && (obj_count < MAX_OBJECTS);
    wire wrong_label = in_bit && (top_label != 0) && (top_label < left_label);

    reg [4:0] cur_label;

    always @(*) begin
        if (!in_bit)
            cur_label = 0;
        else if (new_object)
            cur_label = obj_count + 1;
        else if (top_label == 0)
            cur_label = left_label;
        else if (left_label == 0)
            cur_label = top_label;
        else if (top_label < left_label)
            cur_label = top_label;
        else
            cur_label = left_label;
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            obj_count  <= 0;
            left_label <= 0;
            for (i = 0; i < WIDTH; i = i + 1)
                label_row[i] <= 0;
        end
        else if (in_valid) begin
            if (new_object)
                obj_count <= obj_count + 1;
            else if (wrong_label)
                obj_count <= obj_count - 1;

            if (x == WIDTH-1)
                left_label <= 0;
            else
                left_label <= cur_label;

            label_row[0] <= cur_label;
            for (i = 1; i < WIDTH; i = i + 1) begin
                if (wrong_label && label_row[i-1] == left_label)
                    label_row[i] <= top_label;
                else
                    label_row[i] <= label_row[i-1];
            end
        end
    end

    reg [4:0] id;
    reg       first_pixel;
    reg [6:0] px, py;
    reg [6:0] start_x;
    reg [6:0] left_x;

    always @(posedge clk) begin
        if (!rst_n)
            id <= 0;
        else if (in_valid)
            id <= cur_label;
        else
            id <= 0;
    end

    always @(posedge clk) begin
        if (in_valid) begin
            first_pixel <= new_object;
            px          <= x;
            py          <= y;

            if (wrong_label)
                left_x <= start_x;
            else
                left_x <= x;

            if (new_object)
                start_x <= x;
        end
    end

    reg [6:0] xmin [0:MAX_OBJECTS];
    reg [6:0] xmax [0:MAX_OBJECTS];
    reg [6:0] ymin [0:MAX_OBJECTS];
    reg [6:0] ymax [0:MAX_OBJECTS];

    always @(posedge clk) begin
        if (!rst_n) begin
            for (j = 0; j <= MAX_OBJECTS; j = j + 1) begin
                xmin[j] <= WIDTH-1;
                ymin[j] <= HEIGHT-1;
                xmax[j] <= 0;
                ymax[j] <= 0;
            end
        end
        else if (id != 0) begin
            if (first_pixel) begin
                xmin[id] <= px;
                xmax[id] <= px;
                ymin[id] <= py;
                ymax[id] <= py;
            end
            else begin
                if (left_x < xmin[id]) xmin[id] <= left_x;
                if (px > xmax[id])     xmax[id] <= px;
                if (py < ymin[id])     ymin[id] <= py;
                if (py > ymax[id])     ymax[id] <= py;
            end
        end
    end

    assign bbox_out = {xmin[bbox_rd_id], ymin[bbox_rd_id], xmax[bbox_rd_id], ymax[bbox_rd_id]};

endmodule

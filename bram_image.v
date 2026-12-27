`timescale 1ns / 1ps

module bram_image #(
    parameter DATA_WIDTH = 24,
    parameter INIT_FILE  = ""
)(
    input  wire                  clk,
    input  wire                  we,
    input  wire [13:0]           addr,
    input  wire [DATA_WIDTH-1:0] din,
    output reg  [DATA_WIDTH-1:0] dout
);

    (* ram_style = "block", rom_style = "block" *)
    reg [DATA_WIDTH-1:0] mem [0:16383];

    initial begin
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, mem);
    end

    always @(posedge clk) begin
        if (we)
            mem[addr] <= din;
        dout <= mem[addr];
    end

endmodule

`timescale 1ns / 1ps

module tb_async_fifo;

    localparam DATA_WIDTH = 8;
    localparam ADDR_WIDTH = 3;

    reg                   wr_clk   = 0;
    reg                   wr_rst_n = 0;
    reg                   wr_en    = 0;
    reg  [DATA_WIDTH-1:0] wr_data  = 0;

    reg                   rd_clk   = 0;
    reg                   rd_rst_n = 0;
    reg                   rd_en    = 0;

    wire                  wr_full;
    wire [DATA_WIDTH-1:0] rd_data;
    wire                  rd_empty;

    integer i;

    always #5  wr_clk = ~wr_clk;
    always #14 rd_clk = ~rd_clk;

    async_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) dut (
        .wr_clk   (wr_clk),
        .wr_rst_n (wr_rst_n),
        .wr_en    (wr_en),
        .wr_data  (wr_data),
        .wr_full  (wr_full),
        .rd_clk   (rd_clk),
        .rd_rst_n (rd_rst_n),
        .rd_en    (rd_en),
        .rd_data  (rd_data),
        .rd_empty (rd_empty)
    );

    initial begin
        $dumpfile("async_fifo.vcd");
        $dumpvars(0, tb_async_fifo);

        #40;
        wr_rst_n = 1'b1;
        rd_rst_n = 1'b1;
        #20;

        $display("--- Starting Burst Write (10 attempts into 8-shelf FIFO) ---");
        for (i = 0; i < 10; i = i + 1) begin
            @(posedge wr_clk);
            #1;
            wr_en   = 1'b1;
            wr_data = 8'hA0 + i[7:0];
            $display("Write attempt %0d: data=0x%0h, wr_full=%b", i, wr_data, wr_full);
        end
        @(posedge wr_clk);
        #1;
        wr_en = 1'b0;

        repeat (4) @(posedge rd_clk);

        $display("--- Starting Burst Read (10 attempts) ---");
        for (i = 0; i < 10; i = i + 1) begin
            @(posedge rd_clk);
            #1;
            if (!rd_empty) begin
                $display("Read byte %0d = 0x%0h (rd_empty=%b)", i, rd_data, rd_empty);
            end else begin
                $display("Read attempt %0d blocked: FIFO is EMPTY (rd_empty=%b)", i, rd_empty);
            end
            rd_en = 1'b1;
        end
        @(posedge rd_clk);
        #1;
        rd_en = 1'b0;

        #50;
        $display("--- Simulation Complete ---");
        $finish;
    end

endmodule
module async_fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 3
) (
    input  wire                  wr_clk,
    input  wire                  wr_rst_n,
    input  wire                  wr_en,
    input  wire [DATA_WIDTH-1:0] wr_data,
    output wire                  wr_full,

    input  wire                  rd_clk,
    input  wire                  rd_rst_n,
    input  wire                  rd_en,
    output wire [DATA_WIDTH-1:0] rd_data,
    output wire                  rd_empty
);

    wire [ADDR_WIDTH-1:0] wr_addr;
    wire [ADDR_WIDTH-1:0] rd_addr;
    wire [ADDR_WIDTH:0]   wptr;
    wire [ADDR_WIDTH:0]   rptr;
    wire [ADDR_WIDTH:0]   wq2_rptr;
    wire [ADDR_WIDTH:0]   rq2_wptr;

    sync_2ff #(
        .WIDTH(ADDR_WIDTH + 1)
    ) u_sync_r2w (
        .clk   (wr_clk),
        .rst_n (wr_rst_n),
        .din   (rptr),
        .dout  (wq2_rptr)
    );

    sync_2ff #(
        .WIDTH(ADDR_WIDTH + 1)
    ) u_sync_w2r (
        .clk   (rd_clk),
        .rst_n (rd_rst_n),
        .din   (wptr),
        .dout  (rq2_wptr)
    );

    fifo_mem #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) u_fifo_mem (
        .wr_clk  (wr_clk),
        .wr_en   (wr_en),
        .wr_full (wr_full),
        .wr_addr (wr_addr),
        .wr_data (wr_data),
        .rd_addr (rd_addr),
        .rd_data (rd_data)
    );

    rptr_empty #(
        .ADDR_WIDTH(ADDR_WIDTH)
    ) u_rptr_empty (
        .rd_clk   (rd_clk),
        .rd_rst_n (rd_rst_n),
        .rd_en    (rd_en),
        .rq2_wptr (rq2_wptr),
        .rd_empty (rd_empty),
        .rd_addr  (rd_addr),
        .rptr     (rptr)
    );

    wptr_full #(
        .ADDR_WIDTH(ADDR_WIDTH)
    ) u_wptr_full (
        .wr_clk   (wr_clk),
        .wr_rst_n (wr_rst_n),
        .wr_en    (wr_en),
        .wq2_rptr (wq2_rptr),
        .wr_full  (wr_full),
        .wr_addr  (wr_addr),
        .wptr     (wptr)
    );

endmodule
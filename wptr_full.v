module wptr_full #(
    parameter ADDR_WIDTH = 3
) (
    input  wire                  wr_clk,
    input  wire                  wr_rst_n,
    input  wire                  wr_en,
    input  wire [ADDR_WIDTH:0]   wq2_rptr,
    output reg                   wr_full,
    output wire [ADDR_WIDTH-1:0] wr_addr,
    output reg  [ADDR_WIDTH:0]   wptr
);

    reg  [ADDR_WIDTH:0] wbin;
    wire [ADDR_WIDTH:0] wbin_next;
    wire [ADDR_WIDTH:0] wgray_next;
    wire                wfull_val;

    assign wbin_next  = wbin + (wr_en && !wr_full);
    assign wgray_next = (wbin_next >> 1) ^ wbin_next;
    assign wr_addr    = wbin[ADDR_WIDTH-1:0];

    always @(posedge wr_clk or negedge wr_rst_n) begin
        if (!wr_rst_n) begin
            wbin <= {(ADDR_WIDTH+1){1'b0}};
            wptr <= {(ADDR_WIDTH+1){1'b0}};
        end else begin
            wbin <= wbin_next;
            wptr <= wgray_next;
        end
    end

    assign wfull_val = (wgray_next == {~wq2_rptr[ADDR_WIDTH:ADDR_WIDTH-1],
                                       wq2_rptr[ADDR_WIDTH-2:0]});

    always @(posedge wr_clk or negedge wr_rst_n) begin
        if (!wr_rst_n) begin
            wr_full <= 1'b0;
        end else begin
            wr_full <= wfull_val;
        end
    end

endmodule
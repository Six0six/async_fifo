module rptr_empty #(
    parameter ADDR_WIDTH = 3
) (
    input  wire                  rd_clk,
    input  wire                  rd_rst_n,
    input  wire                  rd_en,
    input  wire [ADDR_WIDTH:0]   rq2_wptr,
    output reg                   rd_empty,
    output wire [ADDR_WIDTH-1:0] rd_addr,
    output reg  [ADDR_WIDTH:0]   rptr
);

    reg  [ADDR_WIDTH:0] rbin;
    wire [ADDR_WIDTH:0] rbin_next;
    wire [ADDR_WIDTH:0] rgray_next;
    wire                rempty_val;

    assign rbin_next  = rbin + (rd_en && !rd_empty);
    assign rgray_next = (rbin_next >> 1) ^ rbin_next;
    assign rd_addr    = rbin[ADDR_WIDTH-1:0];

    always @(posedge rd_clk or negedge rd_rst_n) begin
        if (!rd_rst_n) begin
            rbin <= {(ADDR_WIDTH+1){1'b0}};
            rptr <= {(ADDR_WIDTH+1){1'b0}};
        end else begin
            rbin <= rbin_next;
            rptr <= rgray_next;
        end
    end

    assign rempty_val = (rgray_next == rq2_wptr);

    always @(posedge rd_clk or negedge rd_rst_n) begin
        if (!rd_rst_n) begin
            rd_empty <= 1'b1;
        end else begin
            rd_empty <= rempty_val;
        end
    end

endmodule
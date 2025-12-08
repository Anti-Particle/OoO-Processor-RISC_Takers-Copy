module buffer_queue #(
    parameter   DEPTH = 16,
    parameter   WIDTH = 32,
    parameter ADDR_WIDTH = $clog2(DEPTH)

) (
    input  logic             clk,
    input  logic             rst,

    input  logic             we0,
    input  logic [WIDTH-1:0] wdata0,
    input  logic             we1,
    input  logic [WIDTH-1:0] wdata1,
    input  logic             re0,
    output logic [WIDTH-1:0] rdata0,
    input  logic             re1,
    output logic [WIDTH-1:0] rdata1,
    output logic             full,
    output logic             almost_full,
    output logic almost_empty,
    output logic             empty,
    input logic branch_mispredict,

    output logic [WIDTH-1:0] last_inst
);

logic [ADDR_WIDTH:0]   wptr,wptr_next;
logic [ADDR_WIDTH:0]   rptr, rptr_next;
logic [WIDTH-1 : 0] queue[DEPTH];

logic [ADDR_WIDTH:0] wptr_plus;
assign wptr_plus = wptr + 1'b1;

logic [ADDR_WIDTH:0] rptr_plus;
assign rptr_plus = rptr + 1'b1;
  
always_comb begin
    wptr_next = wptr;
    rptr_next = rptr;
    if(we0 && !full) begin
        wptr_next = wptr_next + 1'b1;
    end
    if(we1 && !full && !almost_full) begin
        wptr_next = wptr_next + 1'b1;
    end
    if(re0 && (wptr != rptr)) begin
        rptr_next = rptr_next + 1'b1;
    end
    if(re1 && wptr != rptr && !almost_empty) begin
        rptr_next = rptr_next + 1'b1;
    end
end

always_ff @ (posedge clk) begin
    if (rst || branch_mispredict) begin
        wptr <= '0;
        rptr <= '0;
        queue <= '{default: '0};
    end else begin
        wptr <= wptr_next;
        rptr <= rptr_next;
    end
    if (we0 && !full && !branch_mispredict) begin
        queue[wptr[ADDR_WIDTH-1:0]] <= wdata0;
    end
    if(we1 && !full && !almost_full && !branch_mispredict) begin
        queue[wptr_plus[ADDR_WIDTH-1:0]] <= wdata1;
    end

end

logic [ADDR_WIDTH:0] diff;
assign diff = wptr - rptr;

logic [ADDR_WIDTH:0] one;
assign one[ADDR_WIDTH:1] = '0;
assign one[0] = 1'b1;

assign rdata0 = (branch_mispredict ? '0 : queue[rptr[ADDR_WIDTH-1:0]]);
assign rdata1 = (branch_mispredict ? '0 : queue[rptr_plus[ADDR_WIDTH-1:0]]);
assign full  = (branch_mispredict ? '0 : (wptr[ADDR_WIDTH] != rptr[ADDR_WIDTH]) && (wptr[ADDR_WIDTH-1:0] == rptr[ADDR_WIDTH-1:0]));
assign almost_full = (branch_mispredict ? '0 : (wptr_plus[ADDR_WIDTH] != rptr[ADDR_WIDTH]) && (wptr_plus[ADDR_WIDTH-1:0] == rptr[ADDR_WIDTH-1:0]));
assign empty = (branch_mispredict ? 1'b1 :(wptr == rptr));
assign almost_empty = (diff == one);

logic [ADDR_WIDTH:0] last_ptr;
assign last_ptr = wptr - 1'b1;

// Debug
// logic [WIDTH-1:0] lasty = queue[last_ptr[ADDR_WIDTH-1:0]];

assign last_inst = (empty) ? '0 : queue[last_ptr[ADDR_WIDTH-1:0]];

endmodule

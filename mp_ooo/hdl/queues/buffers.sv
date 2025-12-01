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
    input  logic             re,
    output logic [WIDTH-1:0] rdata,
    output logic             full,
    output logic             almost_full,
    output logic             empty,
    input logic comm_branch_taken
);

logic [ADDR_WIDTH:0]   wptr,wptr_next;
logic [ADDR_WIDTH:0]   rptr, rptr_next;
logic [WIDTH-1 : 0] queue[DEPTH];

logic [ADDR_WIDTH:0] wptr_plus;
assign wptr_plus = wptr + 1'b1;
  
always_comb begin
    wptr_next = wptr;
    rptr_next = rptr;
    if(we0 && !full) begin
        wptr_next = wptr_next + 1'b1;
    end
    if(we1 && !full && !almost_full) begin
        wptr_next = wptr_next + 1'b1;
    end
    if(re && (wptr != rptr)) begin
        rptr_next = rptr + 1'b1;
    end
end

always_ff @ (posedge clk) begin
    if (rst || comm_branch_taken) begin
        wptr <= '0;
        rptr <= '0;
        queue <= '{default: '0};
    end else begin
        wptr <= wptr_next;
        rptr <= rptr_next;
    end
    if (we0 && !full && !comm_branch_taken) begin
        queue[wptr[ADDR_WIDTH-1:0]] <= wdata0;
    end
    if(we1 && !full && !almost_full && !comm_branch_taken) begin
        queue[wptr_plus[ADDR_WIDTH-1:0]] <= wdata1;
    end
end


assign rdata = (comm_branch_taken ? '0 : queue[rptr[ADDR_WIDTH-1:0]]);
assign full  = (comm_branch_taken ? '0 : (wptr[ADDR_WIDTH] != rptr[ADDR_WIDTH]) && (wptr[ADDR_WIDTH-1:0] == rptr[ADDR_WIDTH-1:0]));
assign almost_full = (comm_branch_taken ? '0 : (wptr_plus[ADDR_WIDTH] != rptr[ADDR_WIDTH]) && (wptr_plus[ADDR_WIDTH-1:0] == rptr[ADDR_WIDTH-1:0]));
assign empty = (comm_branch_taken ? 1'b1 :(wptr == rptr));

endmodule

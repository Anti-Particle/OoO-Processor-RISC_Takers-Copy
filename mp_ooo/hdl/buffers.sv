module buffer_queue #(
    parameter   DEPTH = 16,
    parameter   WIDTH = 32,
    parameter ADDR_WIDTH = $clog2(DEPTH)

) (
    input  logic             clk,
    input  logic             rst,

    input  logic             we,
    input  logic [WIDTH-1:0] wdata,
    input  logic             re,
    output logic [WIDTH-1:0] rdata,
    output logic             full,
    output logic             empty
);

logic [ADDR_WIDTH:0]   wptr,wptr_next;
logic [ADDR_WIDTH:0]   rptr, rptr_next;
logic [WIDTH-1 : 0] queue[DEPTH];
  
always_comb begin
    wptr_next = wptr;
    rptr_next = rptr;
    if(we && !full) begin
        wptr_next = wptr + 1'b1;
    end
    if(re && (wptr != rptr)) begin
        rptr_next = rptr + 1'b1;
    end
end

always_ff @ (posedge clk) begin
    if (rst) begin
        wptr <= '0;
        rptr <= '0;

        for(integer unsigned i = 0; i < DEPTH; i++) begin
          queue[i] <= '0;
        end
    end else begin
        wptr <= wptr_next;
        rptr <= rptr_next;
    end
    if (we && !full) begin
        queue[wptr[ADDR_WIDTH-1:0]] <= wdata;
    end
end

assign rdata = queue[rptr[ADDR_WIDTH-1:0]];
assign full  = (wptr[ADDR_WIDTH] != rptr[ADDR_WIDTH]) && (wptr[ADDR_WIDTH-1:0] == rptr[ADDR_WIDTH-1:0]);
assign empty = (wptr == rptr);

endmodule
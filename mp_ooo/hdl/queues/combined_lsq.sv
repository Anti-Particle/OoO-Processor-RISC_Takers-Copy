module combined_lsq
import rv32i_types::*;
import centralized_params::*;
 #(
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
    output logic             empty,

    input  logic [5:0]       paddr_index,
    input  logic             index_enable,
    input  logic             comm_branch_taken,
    input  logic             sent_store_to_wb
);

logic [ADDR_WIDTH:0]   wptr,wptr_next;
logic [ADDR_WIDTH:0]   rptr, rptr_next;
logic [WIDTH-1 : 0] queue[DEPTH];
//logic               rs1_upd[DEPTH];
//logic               rs1_upd[DEPTH];

mem_transaction_t queue_debug_data_type[DEPTH];

always_comb begin
  for(integer unsigned i = 0; i < DEPTH; i++)
    queue_debug_data_type[i] = queue[i];
end
  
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
    if (rst || comm_branch_taken) begin
        wptr <= '0;
        rptr <= '0;

        for(integer unsigned i = 0; i < DEPTH; i++) begin
          queue[i] <= '0;
        end
    end else begin
        wptr <= wptr_next;
        rptr <= rptr_next;
    end
    if (we && !full && !comm_branch_taken) begin
        queue[wptr[ADDR_WIDTH-1:0]] <= wdata;
    end
    if(index_enable && !comm_branch_taken) begin
      for(integer unsigned i = 0; i < DEPTH; i++) begin
        if(queue[i][WIDTH-1] && queue[i][WIDTH-4:WIDTH-9] == paddr_index)
          queue[i][WIDTH-2] <= 1'b1;
        if(queue[i][WIDTH-1] && queue[i][WIDTH-10] && queue[i][WIDTH-11:WIDTH-16] == paddr_index)
          queue[i][WIDTH-3] <= 1'b1;
      end
    end
    else if(sent_store_to_wb && !comm_branch_taken) begin
      queue[rptr[ADDR_WIDTH-1:0]][WIDTH-18] <= 1'b1;
    end
end

assign rdata = (comm_branch_taken ? '0 : queue[rptr[ADDR_WIDTH-1:0]]);
assign full  = (comm_branch_taken ? '0 : (wptr[ADDR_WIDTH] != rptr[ADDR_WIDTH]) && (wptr[ADDR_WIDTH-1:0] == rptr[ADDR_WIDTH-1:0]));
assign empty = (comm_branch_taken ? 1'b1 :(wptr == rptr));

endmodule

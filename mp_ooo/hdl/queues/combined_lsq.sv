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

    input  logic             we0,
    input  logic [WIDTH-1:0] wdata0,
    input  logic             we1,
    input  logic [WIDTH-1:0] wdata1,
    input  logic             re,
    output logic [WIDTH-1:0] rdata,
    output logic             full,
    output logic             almost_full,
    output logic             empty,

    input  logic [5:0]       paddr_index0,
    input  logic             index_enable0,
    input  logic [5:0]       paddr_index1,
    input  logic             index_enable1,
    input  logic [5:0]          paddr_index2,
    input  logic                index_enable2,

    input  logic [5:0]          paddr_index3,
    input  logic                index_enable3,

    input  logic [5:0]          paddr_index4,
    input  logic                index_enable4,

    input  logic [5:0]          paddr_index5,
    input  logic                index_enable5,
    input  logic             branch_mispredict,
    input  logic             sent_store_to_wb
);

logic [ADDR_WIDTH:0]   wptr,wptr_next;
logic [ADDR_WIDTH:0]   rptr, rptr_next;
logic [WIDTH-1 : 0] queue[DEPTH];
//logic               rs1_upd[DEPTH];
//logic               rs1_upd[DEPTH];

mem_transaction_t queue_debug_data_type[DEPTH];

logic [ADDR_WIDTH:0] wptr_plus;
assign wptr_plus = wptr + 1'b1;

always_comb begin
  for(integer unsigned i = 0; i < DEPTH; i++)
    queue_debug_data_type[i] = queue[i];
end
  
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
    if (rst || branch_mispredict) begin
        wptr <= '0;
        rptr <= '0;

        for(integer unsigned i = 0; i < DEPTH; i++) begin
          queue[i] <= '0;
        end
    end else begin
        wptr <= wptr_next;
        rptr <= rptr_next;
    end
    if (we0 && !full && !branch_mispredict) begin
        queue[wptr[ADDR_WIDTH-1:0]] <= wdata0;
    end
    if(we1 && we0 && !full && !almost_full && !branch_mispredict) begin
        queue[wptr_plus[ADDR_WIDTH-1:0]] <= wdata1;
    end
    else if(we1 && !we0 && !full && !almost_full && !branch_mispredict) begin
        queue[wptr[ADDR_WIDTH-1:0]] <= wdata1;
    end
    if(!branch_mispredict && (index_enable0 || index_enable1 || index_enable2 || index_enable3 || index_enable4 || index_enable5)) begin
        for(integer unsigned i = 0; i < DEPTH; i++) begin
            if(index_enable0 && queue[i][WIDTH-1] && queue[i][WIDTH-4:WIDTH-9] == paddr_index0)
            queue[i][WIDTH-2] <= 1'b1;
            if(index_enable0 && queue[i][WIDTH-1] && queue[i][WIDTH-10] && queue[i][WIDTH-11:WIDTH-16] == paddr_index0)
            queue[i][WIDTH-3] <= 1'b1;
            if(index_enable1 && queue[i][WIDTH-1] && queue[i][WIDTH-4:WIDTH-9] == paddr_index1)
            queue[i][WIDTH-2] <= 1'b1;
            if(index_enable1 && queue[i][WIDTH-1] && queue[i][WIDTH-10] && queue[i][WIDTH-11:WIDTH-16] == paddr_index1)
            queue[i][WIDTH-3] <= 1'b1;
            if(index_enable2 && queue[i][WIDTH-1] && queue[i][WIDTH-4:WIDTH-9] == paddr_index2)
            queue[i][WIDTH-2] <= 1'b1;
            if(index_enable2 && queue[i][WIDTH-1] && queue[i][WIDTH-10] && queue[i][WIDTH-11:WIDTH-16] == paddr_index2)
            queue[i][WIDTH-3] <= 1'b1;
            if(index_enable3 && queue[i][WIDTH-1] && queue[i][WIDTH-4:WIDTH-9] == paddr_index3)
            queue[i][WIDTH-2] <= 1'b1;
            if(index_enable3 && queue[i][WIDTH-1] && queue[i][WIDTH-10] && queue[i][WIDTH-11:WIDTH-16] == paddr_index3)
            queue[i][WIDTH-3] <= 1'b1;
            if(index_enable4 && queue[i][WIDTH-1] && queue[i][WIDTH-4:WIDTH-9] == paddr_index4)
            queue[i][WIDTH-2] <= 1'b1;
            if(index_enable4 && queue[i][WIDTH-1] && queue[i][WIDTH-10] && queue[i][WIDTH-11:WIDTH-16] == paddr_index4)
            queue[i][WIDTH-3] <= 1'b1;
            if(index_enable5 && queue[i][WIDTH-1] && queue[i][WIDTH-4:WIDTH-9] == paddr_index5)
            queue[i][WIDTH-2] <= 1'b1;
            if(index_enable5 && queue[i][WIDTH-1] && queue[i][WIDTH-10] && queue[i][WIDTH-11:WIDTH-16] == paddr_index5)
            queue[i][WIDTH-3] <= 1'b1;
        end
    end
    else if(sent_store_to_wb && !branch_mispredict) begin
      queue[rptr[ADDR_WIDTH-1:0]][WIDTH-18] <= 1'b1;
    end
end

assign rdata = (branch_mispredict ? '0 : queue[rptr[ADDR_WIDTH-1:0]]);
assign full  = (branch_mispredict ? '0 : (wptr[ADDR_WIDTH] != rptr[ADDR_WIDTH]) && (wptr[ADDR_WIDTH-1:0] == rptr[ADDR_WIDTH-1:0]));
assign almost_full = (branch_mispredict ? '0 : (wptr_plus[ADDR_WIDTH] != rptr[ADDR_WIDTH]) && (wptr_plus[ADDR_WIDTH-1:0] == rptr[ADDR_WIDTH-1:0]));
assign empty = (branch_mispredict ? 1'b1 :(wptr == rptr));

endmodule

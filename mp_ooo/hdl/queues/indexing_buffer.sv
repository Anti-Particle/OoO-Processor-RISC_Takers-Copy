module indexing_buffer_queue
import centralized_params::*;
import rv32i_types::*;
#(
    parameter   DEPTH = 16,
    parameter   WIDTH = 32,
    parameter ADDR_WIDTH = $clog2(DEPTH)

) 
// Same as buffer_queue, but allows for indexing into queue using index when index_enable is high
// Performs a bitmask OR on the current value of the queue and index_data
// Use wptr_index as ROB index when allocating, so that can later access proper index into queue
// wptr_index = index into queue when we is high
(
    input  logic             clk,
    input  logic             rst,

    input logic [ADDR_WIDTH-1:0] index,
    input logic index_enable,
    input logic [WIDTH-1:0] index_data,

    input  logic             we,
    input  logic [WIDTH-1:0] wdata,
    input  logic             re,
    output logic [ADDR_WIDTH-1:0] wptr_index,
    output logic [WIDTH-1:0] rdata,
    output logic             full,
    output logic             empty,
    input logic wb_branch_taken,
    input logic comm_branch_taken
);

logic [ADDR_WIDTH:0]   wptr,wptr_next;
logic [ADDR_WIDTH:0]   rptr, rptr_next;
logic [WIDTH-1 : 0] queue[DEPTH];
logic [WIDTH-1 : 0] queue_next[DEPTH];



rob_type rob_type_debug[DEPTH];

always_comb begin
    for(integer i = 0; i < DEPTH; i++) begin
        rob_type_debug[i] = queue[i];
    end
end
  
always_comb begin
    wptr_next = wptr;
    rptr_next = rptr;
    if(we && !full && !comm_branch_taken) begin
        wptr_next = wptr + 1'b1;
    end
    if(re && (wptr != rptr)) begin
        rptr_next = rptr + 1'b1;
    end
    // if(re) begin    // If testing without writing first
    //     rptr_next = rptr + 1'b1;
    // end
end

always_comb begin
    queue_next = queue;
    if (we && !full && !comm_branch_taken) begin
        queue_next[wptr[ADDR_WIDTH-1:0]] = wdata;
    end
    if(index_enable && !comm_branch_taken) begin
        queue_next[index] = queue_next[index] | index_data;
        queue_next[index][370] = wb_branch_taken;       // Hardcoded for now
    end

    if(re && !comm_branch_taken) begin
        queue_next[rptr[ADDR_WIDTH-1:0]] = '0;
    end
end

always_ff @ (posedge clk) begin
    if (rst || comm_branch_taken) begin
        wptr <= '0;
        rptr <= '0;
        queue <= '{default: '0};
        // queue <= '{default: 32'hFFFF};  // If test changes to values when updating RRAT
    end else begin
        wptr <= wptr_next;
        rptr <= rptr_next;
        queue <= queue_next;
    end
end


assign rdata = (comm_branch_taken ? '0 : queue[rptr[ADDR_WIDTH-1:0]]);
assign full  = (comm_branch_taken ? '0 : (wptr[ADDR_WIDTH] != rptr[ADDR_WIDTH]) && (wptr[ADDR_WIDTH-1:0] == rptr[ADDR_WIDTH-1:0]));
assign empty = (wptr == rptr);
assign wptr_index = wptr[ADDR_WIDTH-1:0];

endmodule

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

    input logic [ADDR_WIDTH-1:0] index0,
    input logic index_enable0,
    input logic [WIDTH-1:0] index_data0,

    input logic [ADDR_WIDTH-1:0] index1,
    input logic index_enable1,
    input logic [WIDTH-1:0] index_data1,

    input logic [ADDR_WIDTH-1:0] index2,
    input logic index_enable2,
    input logic [WIDTH-1:0] index_data2,

    input logic [ADDR_WIDTH-1:0] index3,
    input logic index_enable3,
    input logic [WIDTH-1:0] index_data3,

    input logic [ADDR_WIDTH-1:0] index4,
    input logic index_enable4,
    input logic [WIDTH-1:0] index_data4,

    input logic [ADDR_WIDTH-1:0] index5,
    input logic index_enable5,
    input logic [WIDTH-1:0] index_data5,

    input  logic             we0,
    input  logic [WIDTH-1:0] wdata0,
    input  logic             we1,
    input  logic [WIDTH-1:0] wdata1,
    input  logic             re0,
    input  logic             re1,
    output logic [ADDR_WIDTH-1:0] wptr_index,
    output logic [ADDR_WIDTH-1:0] wptr_plus_index,
    output logic [WIDTH-1:0] rdata0,
    output  logic [WIDTH-1:0]           rdata1,
    output logic             full,
    output logic             almost_full,
    output logic             almost_empty,
    output logic             empty,
    input logic wb_branch_taken,
    input logic branch_mispredict
);

logic [ADDR_WIDTH:0]   wptr,wptr_next;
logic [ADDR_WIDTH:0]   rptr, rptr_next;
logic [WIDTH-1 : 0] queue[DEPTH];
logic [WIDTH-1 : 0] queue_next[DEPTH];

rob_type rob_type_debug[DEPTH];

logic [ADDR_WIDTH:0] rptr_plus;
assign rptr_plus = rptr + 1'b1;

logic [ADDR_WIDTH:0] wptr_plus;
assign wptr_plus = wptr + 1'b1;

always_comb begin
    for(integer i = 0; i < DEPTH; i++) begin
        rob_type_debug[i] = queue[i];
    end
end
  
always_comb begin
    wptr_next = wptr;
    rptr_next = rptr;
    if(we0 && !full && !branch_mispredict) begin
        wptr_next = wptr_next + 1'b1;
    end
    if(we1 && !full && !almost_full && !branch_mispredict) begin
        wptr_next = wptr_next + 1'b1;
    end
    if(re0 && (wptr != rptr)) begin
        rptr_next = rptr_next + 1'b1;
    end
    if(re1 && wptr != rptr && !almost_empty) begin
        rptr_next = rptr_next + 1'b1;
    end
    // if(re) begin    // If testing without writing first
    //     rptr_next = rptr + 1'b1;
    // end
end

always_comb begin
    queue_next = queue;
    if (we0 && !full && !branch_mispredict) begin
        queue_next[wptr[ADDR_WIDTH-1:0]] = wdata0;
    end
    if (we1 && !full && !almost_full && !branch_mispredict) begin
        queue_next[wptr_plus[ADDR_WIDTH-1:0]] = wdata1;
    end
    if(index_enable0 && !branch_mispredict) begin
        queue_next[index0][372:0] = '0;
        queue_next[index0] = queue_next[index0] | index_data0;
    end

    if(index_enable1 && !branch_mispredict) begin
        queue_next[index1][372:0] = '0;
        queue_next[index1] = queue_next[index1] | index_data1;
    end

    if(index_enable2 && !branch_mispredict) begin
        queue_next[index2][372:0] = '0;
        queue_next[index2] = queue_next[index2] | index_data2;
    end

    if(index_enable3 && !branch_mispredict) begin
        queue_next[index3][372:0] = '0;
        queue_next[index3] = queue_next[index3] | index_data3;
    end

    if(index_enable4 && !branch_mispredict) begin
        queue_next[index4][372:0] = '0;
        queue_next[index4] = queue_next[index4] | index_data4;
    end

    if(index_enable5 && !branch_mispredict) begin
        queue_next[index5][372:0] = '0;
        queue_next[index5] = queue_next[index5] | index_data5;
        queue_next[index5][373] = wb_branch_taken;
    end

    if(re0 && !branch_mispredict) begin
        queue_next[rptr[ADDR_WIDTH-1:0]] = '0;
    end
    if(re1 && !branch_mispredict && !almost_empty && wptr != rptr) begin
        queue_next[rptr_plus[ADDR_WIDTH-1:0]] = '0;
    end
end 

logic gated_clk0;
assign gated_clk0 = (clk & (rst | branch_mispredict | (we0 && !full && !branch_mispredict) | (we1 && !full && !almost_full && !branch_mispredict) |
                        (index_enable0 && !branch_mispredict) | (index_enable1 && !branch_mispredict) | (index_enable2 && !branch_mispredict) |
                        (index_enable3 && !branch_mispredict) | (index_enable4 && !branch_mispredict) | (index_enable5 && !branch_mispredict) |
                        (re0 && !branch_mispredict) | (re1 && !branch_mispredict && !almost_empty && wptr != rptr)));

always_ff @ (posedge gated_clk0) begin
    if (rst || branch_mispredict) begin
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

logic [ADDR_WIDTH:0] diff;
assign diff = wptr - rptr;

assign rdata0 = (branch_mispredict ? '0 : queue[rptr[ADDR_WIDTH-1:0]]);
assign rdata1 = (branch_mispredict ? '0 : queue[rptr_plus[ADDR_WIDTH-1:0]]);
assign full  = (branch_mispredict ? '0 : (wptr[ADDR_WIDTH] != rptr[ADDR_WIDTH]) && (wptr[ADDR_WIDTH-1:0] == rptr[ADDR_WIDTH-1:0]));
assign empty = (wptr == rptr);
// assign almost_empty = (wptr[ADDR_WIDTH] == rptr[ADDR_WIDTH] && wptr[ADDR_WIDTH-1:0] == rptr_plus[ADDR_WIDTH-1:0]); 
assign almost_empty = (diff == '0);
assign almost_full = (branch_mispredict ? '0 : (wptr_plus[ADDR_WIDTH] != rptr[ADDR_WIDTH]) && (wptr_plus[ADDR_WIDTH-1:0] == rptr[ADDR_WIDTH-1:0]));
assign wptr_index = wptr[ADDR_WIDTH-1:0];
assign wptr_plus_index = wptr_plus[ADDR_WIDTH-1:0];

endmodule

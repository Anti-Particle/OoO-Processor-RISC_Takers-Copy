module free_list 
import centralized_params::*;
#(
    parameter   DEPTH = 32,
    parameter   WIDTH = 6,  // Width of paddr
    parameter ADDR_WIDTH = $clog2(DEPTH)

) 
(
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
    output logic             empty,
    output logic            almost_full,
    output logic             almost_empty,
    input logic branch_mispredict
);

// same logic as normal buffer with different reset behavior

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
    if (rst) begin
        wptr <= DEPTH[ADDR_WIDTH:0];     // Mark free list full open rst       hardcoding for now, fix shortly
        //wptr <= '0; // If want to test commit even without allocating
        rptr <= '0;
        // for i = 0 to DEPTH - 1...
        
        // for loop
        // = DEPTH'(i)
        queue[0]  <= 6'd32; 
        queue[1]  <= 6'd33;  
        queue[2]  <= 6'd34;  
        queue[3]  <= 6'd35;  
        queue[4]  <= 6'd36;
        queue[5]  <= 6'd37;
        queue[6]  <= 6'd38;
        queue[7]  <= 6'd39;
        queue[8]  <= 6'd40;
        queue[9]  <= 6'd41;
        queue[10] <= 6'd42;
        queue[11] <= 6'd43;
        queue[12] <= 6'd44;
        queue[13] <= 6'd45;
        queue[14] <= 6'd46;
        queue[15] <= 6'd47;
        queue[16] <= 6'd48;
        queue[17] <= 6'd49;
        queue[18] <= 6'd50;
        queue[19] <= 6'd51;
        queue[20] <= 6'd52;
        queue[21] <= 6'd53;
        queue[22] <= 6'd54;
        queue[23] <= 6'd55;
        queue[24] <= 6'd56;
        queue[25] <= 6'd57;
        queue[26] <= 6'd58;
        queue[27] <= 6'd59;
        queue[28] <= 6'd60;
        queue[29] <= 6'd61;
        queue[30] <= 6'd62;
        queue[31] <= 6'd63;
    end 
    else if(branch_mispredict) begin
        rptr <= rptr;
        wptr[ADDR_WIDTH - 1:0] <= rptr[ADDR_WIDTH-1:0];
        wptr[ADDR_WIDTH] <= !rptr[ADDR_WIDTH];
    end
    else begin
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

assign rdata0 = (branch_mispredict ? '0 : queue[rptr[ADDR_WIDTH-1:0]]);
assign rdata1 = (branch_mispredict ? '0 : queue[rptr_plus[ADDR_WIDTH-1:0]]);
assign full  = (branch_mispredict ? 1'b1 : (wptr[ADDR_WIDTH] != rptr[ADDR_WIDTH]) && (wptr[ADDR_WIDTH-1:0] == rptr[ADDR_WIDTH-1:0]));
assign almost_full = (branch_mispredict ? '0 : (wptr_plus[ADDR_WIDTH] != rptr[ADDR_WIDTH]) && (wptr_plus[ADDR_WIDTH-1:0] == rptr[ADDR_WIDTH-1:0]));
assign empty = (branch_mispredict ? '0 : (wptr == rptr));
assign almost_empty = (diff == '0);

endmodule

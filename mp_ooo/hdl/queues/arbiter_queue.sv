module arbiter_queue
import rv32i_types::*;
import bram_types::*;
# (
    parameter DEPTH = 4,
    parameter WIDTH = $bits(bqueue_entry_t),
    parameter ADDR_WIDTH = $clog2(DEPTH)
)
/*
    typedef struct packed {
      logic valid;
      bram_type_t bmem_trans_type;
      logic [31:0] addr;
    } bqueue_entry_t;
*/
(   
    input  logic                clk, 
    input  logic                rst,
    
    input  logic                we0,
    input  logic                re,
    input  logic [WIDTH-1:0]    wdata0,
    input  logic [31:0] re0_addr,     // Length tbd
    input logic [31:0] req_1_addr,
    output logic [WIDTH-1:0]    rdata,
    
    output logic                full,
    output logic                empty,
    output logic                not_ready,
    input logic                 branch_mispredict,
    output logic        in_queue,
    output bram_type_t in_queue_transaction
);

bqueue_entry_t bqueue_debug[DEPTH];

logic [WIDTH-1:0] data[DEPTH];  // Contains addr, data/instr, valid
logic [WIDTH-1:0] data_next[DEPTH];
assign data_next = data;
integer w_i0;
integer make_ready; // 0 for neither, 1 for rs1, 2 for rs2

integer read_index;

always_comb begin
    for(integer i = 0; i < DEPTH; i++) begin
        bqueue_debug[i] = data[i];
    end
end


always_comb begin
    empty = 1'b1;
    if(!branch_mispredict) begin
        for(integer i = 0; i < DEPTH; i++) begin
            if(data_next[0][i] != '0) begin
                empty = 1'b0;
            end
        end
    end
end

integer free_count;
// always comb logic to select potential read pointer and potential write pointer (use for loop)
always_comb begin
    // w_i logic -> look for valid v == 0
    free_count = 0;
    w_i0 = -1;
    full = '0;
    if(!branch_mispredict) begin
        for(integer i = 0; i < DEPTH; i++) begin
            if(data_next[i][WIDTH-1] == 1'b0) begin
                free_count = free_count + 1;
                if(free_count == 1) begin
                    w_i0 = i;
                end
            end
        end

        full         = (free_count == 0);
    end

    //VALID INSTRUCTION INSIDE QUEUE? TO BE USED ALONGSIDE RS1/2_READY IN EXECUTE
end

// Set read index
always_comb begin
    read_index = -1;
    not_ready = 1'b1;
    rdata = '0;
    if(!branch_mispredict && re) begin
        for(integer unsigned i = 0; i < DEPTH; i++) begin
            if(data_next[i][WIDTH - 1] == 1'b1 && re0_addr == data_next[i][31:0]) begin        // Data[31:0] changed to parameter
                read_index = i;
                not_ready = '0;
                rdata = data_next[i];
                break;
            end
        end

        if(read_index == -1) begin
            not_ready = 1'b1;
        end
    end
end

always_comb begin
    in_queue = '0;
    in_queue_transaction = type_inv;
    if(!branch_mispredict) begin
        for(integer unsigned i = 0; i < DEPTH; i++) begin
            if(data_next[i][WIDTH - 1] == 1'b1 && req_1_addr == data_next[i][31:0]) begin        // Data[31:0] changed to parameter
                in_queue = 1'b1;
                in_queue_transaction = bram_type_t'(data_next[i][WIDTH-2:WIDTH-3]);
                break;
            end
        end
    end
end



always_ff @(posedge clk) begin
    // On reset, assign architectural registers to physical ones in order
    // Zero everything
    if (rst || branch_mispredict) begin
        data <= '{default: '0};
    end
    else begin
        // potentially pop
        if(re && !branch_mispredict && read_index != -1) begin
            // Review below
            data[read_index] <= '0;
        end
        // potentially push
        if(we0 && !branch_mispredict && !full) begin
            if (w_i0 != -1) begin
                data[w_i0] <= wdata0;
            end
        end

    end
end

endmodule

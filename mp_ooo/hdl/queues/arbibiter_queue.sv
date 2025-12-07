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
    output logic [WIDTH-1:0]    rdata,
    
    output logic                full,
    output logic                empty,
    output logic                not_ready,
    input logic                 branch_mispredict
);

bqueue_entry_t bqueue_debug[DEPTH];


always_comb begin
    for(integer i = 0; i < DEPTH; i++) begin
        bqueue_debug[i] = data[i];
    end
end

logic [WIDTH-1:0] data[DEPTH];  // Contains addr, data/instr, valid
integer w_i0;
integer make_ready; // 0 for neither, 1 for rs1, 2 for rs2

integer read_index;


always_comb begin
    empty = 1'b1;
    if(!branch_mispredict) begin
        for(integer i = 0; i < DEPTH; i++) begin
            if(data[0][i] != '0) begin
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
            if(data[i][WIDTH-1] == 1'b0) begin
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
    if(!branch_mispredict) begin
        for(integer i = 0; i < DEPTH; i++) begin
            if(data[i][WIDTH - 1] == 1'b1 && re0_addr == data[i][31:0])        // Data[31:0] changed to parameter
                read_index = i;
                not_ready = '0;
        end
    end
end



always_ff @(posedge clk) begin
    // On reset, assign architectural registers to physical ones in order
    // Zero everything
    if (rst || branch_mispredict) begin
        data <= '{default: '0};
        rdata <= '0;
    end
    else begin
        // potentially pop
        if(re && !branch_mispredict && read_index != -1) begin
            // Review below
            rdata <= data[read_index];
            data[read_index] <= '0;
            end
        else begin
            rdata[WIDTH-1:WIDTH-3] <= '0;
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

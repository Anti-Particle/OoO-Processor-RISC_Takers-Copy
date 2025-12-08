module improved_reservation_queue
import rv32i_types::*;
# (
    parameter DEPTH = 4,
    parameter WIDTH = 32,
    parameter ADDR_WIDTH = $clog2(DEPTH)
)
(   
    input  logic                clk, 
    input  logic                rst,
    
    input  logic                we0,
    input  logic                we1,
    input  logic                re,
    input  logic [WIDTH-1:0]    wdata0,
    input  logic [WIDTH-1:0]    wdata1,
    input  logic [ADDR_WIDTH-1:0] read_index,
    output logic [WIDTH-1:0]    rdata,
    
    output logic                full,
    output logic                almost_full,
    output logic                not_ready,
    output logic                empty,

    input  logic [5:0]          paddr_index0,
    input  logic                index_enable0,
    input  logic [5:0]          paddr_index1,
    input  logic                index_enable1,

    input  logic [5:0]          paddr_index2,
    input  logic                index_enable2,

    input  logic [5:0]          paddr_index3,
    input  logic                index_enable3,

    input  logic [5:0]          paddr_index4,
    input  logic                index_enable4,

    input  logic [5:0]          paddr_index5,
    input  logic                index_enable5,

    // Need these to be ready one clock cycle earlier
    output logic [1:0]          ready_output[DEPTH],  // first elem is rs1, second elem is rs2
    output logic                valid_signals[DEPTH],
    input logic branch_mispredict
);

logic v[DEPTH];
logic [WIDTH-1:0] data[DEPTH];
logic[1:0] ready[DEPTH];
integer w_i0;
integer w_i1;
integer index_i;
integer make_ready; // 0 for neither, 1 for rs1, 2 for rs2

logic [1:0] set_ready0 [DEPTH];

integer unsigned int_read_index;
assign int_read_index[ADDR_WIDTH-1:0] = read_index;
assign int_read_index[31:ADDR_WIDTH] = '0;


always_comb begin
    empty = 1'b1;
    if(!branch_mispredict) begin
        for(integer i = 0; i < DEPTH; i++) begin
            if(v[i] != '0) begin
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
    w_i1 = -1;
    full = '0;
    almost_full = '0;
    if(!branch_mispredict) begin
        for(integer i = 0; i < DEPTH; i++) begin
            if(v[i] == 1'b0) begin
                free_count = free_count + 1;
                if(free_count == 1) begin
                    w_i0 = i;
                end
                else if(free_count == 2) begin
                    w_i1 = i;
                end
            end
        end

        full         = (free_count == 0);
        almost_full  = (free_count <= 1);

    end

    // Indexing logic, look for valid register where paddr matches paddr_index

    set_ready0 = '{default: '0};
    for(integer i = 0; i < DEPTH; i++) begin
        if(v[i] == 1'b1) begin
            if(index_enable0 && data[i][WIDTH-4:WIDTH-9] == paddr_index0) begin        // paddr1 == paddr_index
                set_ready0[i][0] = 1'b1;
            end
            if(index_enable0 && data[i][WIDTH-11:WIDTH-16] == paddr_index0) begin    // paddr2 == paddr_index
                set_ready0[i][1] = 1'b1;
            end
            if(index_enable1 && data[i][WIDTH-4:WIDTH-9] == paddr_index1) begin        // paddr1 == paddr_index
                set_ready0[i][0] = 1'b1;
            end
            if(index_enable1 && data[i][WIDTH-11:WIDTH-16] == paddr_index1) begin    // paddr2 == paddr_index
                set_ready0[i][1] = 1'b1;
            end
            if(index_enable2 && data[i][WIDTH-4:WIDTH-9] == paddr_index2) begin        // paddr1 == paddr_index
                set_ready0[i][0] = 1'b1;
            end
            if(index_enable2 && data[i][WIDTH-11:WIDTH-16] == paddr_index2) begin    // paddr2 == paddr_index
                set_ready0[i][1] = 1'b1;
            end
            if(index_enable3 && data[i][WIDTH-4:WIDTH-9] == paddr_index3) begin        // paddr1 == paddr_index
                set_ready0[i][0] = 1'b1;
            end
            if(index_enable3 && data[i][WIDTH-11:WIDTH-16] == paddr_index3) begin    // paddr2 == paddr_index
                set_ready0[i][1] = 1'b1;
            end
            if(index_enable4 && data[i][WIDTH-4:WIDTH-9] == paddr_index4) begin        // paddr1 == paddr_index
                set_ready0[i][0] = 1'b1;
            end
            if(index_enable4 && data[i][WIDTH-11:WIDTH-16] == paddr_index4) begin    // paddr2 == paddr_index
                set_ready0[i][1] = 1'b1;
            end
            if(index_enable5 && data[i][WIDTH-4:WIDTH-9] == paddr_index5) begin        // paddr1 == paddr_index
                set_ready0[i][0] = 1'b1;
            end
            if(index_enable5 && data[i][WIDTH-11:WIDTH-16] == paddr_index5) begin    // paddr2 == paddr_index
                set_ready0[i][1] = 1'b1;
            end
        end
    end

    //VALID INSTRUCTION INSIDE QUEUE? TO BE USED ALONGSIDE RS1/2_READY IN EXECUTE
    if(!branch_mispredict) begin
        for(integer i = 0; i < DEPTH; i++) begin
        valid_signals[i] = data[i][WIDTH-1];
        end
    end
    else begin
        valid_signals = '{default: '0};
    end
    if(!branch_mispredict) begin
        for(integer unsigned i = 0; i < DEPTH; i++) begin
            ready_output[i] = ready[i];
        end
    end
    else begin
        ready_output = '{default: '0};
    end
end



always_ff @(posedge clk) begin
    // On reset, assign architectural registers to physical ones in order
    // Zero everything
    if (rst || branch_mispredict) begin
        // for (integer i = 0; i < DEPTH; ++i) begin
        //     v[i] <= 1'b0;
        //     data[i] <= '0;
        //     ready[i] <= '0;
        // end
        v <= '{default: '0};
        data <= '{default: '0};
        ready <= '{default: '0};
        rdata <= '0;
    end
    else begin
        not_ready <= '0;
        // potentially pop
        if(re && !branch_mispredict) begin

            // Review below
            
            rdata <= data[read_index];
            
            // if i[size:0] == 

            v[read_index] <= '0;
            ready[read_index] <= '0;
            data[read_index] <= '0;
            
                // for(integer unsigned i = 0; i < DEPTH; i++) begin
                //     if(i >= int_read_index) begin
                //     if(i == DEPTH-1) begin
                //         v[i] <= '0;
                //         ready[i] <= '0;
                //         data[i] <= '0;
                //     end
                //     else begin
                //         v[i] <= v[i+1];
                //         ready[i] <= ready[i+1];
                //         data[i] <= data[i+1];
                //     end
                //     end
                // end
            
                // rdata <= data[read_index];
                // for(integer unsigned i = DEPTH - 1; i > 0; i--) begin
                //     if(i > int_read_index) begin
                //     v[i-1] <= v[i];
                //     ready[i-1] <= ready[i];
                //     data[i-1] <= data[i];
                //     end
                // end
            end
        else begin
            not_ready <= 1'b0;
            rdata[WIDTH-1:WIDTH-3] <= '0;
        end
        // potentially push
        if(we0 && !branch_mispredict && !almost_full && !full) begin
            if (w_i0 != -1) begin
                v[w_i0] <= wdata0[WIDTH-1];   // valid
                data[w_i0] <= wdata0;
                ready[w_i0][0] <= wdata0[WIDTH-2];    // paddr1
                if(wdata0[WIDTH-10]) begin       // if paddr2_exists
                ready[w_i0][1] <= wdata0[WIDTH-3];    // paddr2
                end
                else begin
                    ready[w_i0][1] <= 1'b1;  // else imm
                end
            end
        end

        if(we1 && !branch_mispredict && !almost_full) begin
            if (w_i1 != -1) begin
                v[w_i1] <= wdata1[WIDTH-1];   // valid
                data[w_i1] <= wdata1;
                ready[w_i1][0] <= wdata1[WIDTH-2];    // paddr1
                if(wdata1[WIDTH-10]) begin       // if paddr2_exists
                ready[w_i1][1] <= wdata1[WIDTH-3];    // paddr2
                end
                else begin
                    ready[w_i1][1] <= 1'b1;  // else imm
                end
            end
        end

        // potentially index
        if((index_enable0 || index_enable1 || index_enable2 || index_enable3 || index_enable4 || index_enable5) && !branch_mispredict) begin
            for(integer i = 0; i < DEPTH; i++) begin
                if(set_ready0[i][0] == 1'b1) begin
                    ready[i][0] <= 1'b1;        //rs1_ready
                    data[i][WIDTH-2] <= 1'b1;
                end
                if(set_ready0[i][1] == 1'b1) begin
                    ready[i][1] <= 1'b1;        // rs2_ready
                    data[i][WIDTH-3] <= 1'b1;
                 end     
        end
        end
    end
end

endmodule

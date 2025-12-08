module PRF
import rv32i_types::*;
# (
    parameter NUM_EXEC_UNITS = 5,
    parameter FILE_SIZE = 64
)
(   
    input logic rst, clk,
    input logic [$clog2(FILE_SIZE)-1:0] paddr1[NUM_EXEC_UNITS], paddr2[NUM_EXEC_UNITS],                // comes from resevoir queues
    output logic [31:0] pdata1[NUM_EXEC_UNITS], pdata2[NUM_EXEC_UNITS],                                // goes to execute
    input logic we0,                                                                                    // writet to regfile
    input   logic [$clog2(FILE_SIZE)-1:0] waddr0,
    input logic [31:0] wdata0,
    input logic we1,                                                                                    // writet to regfile
    input   logic [$clog2(FILE_SIZE)-1:0] waddr1,
    input logic [31:0] wdata1,
    input logic we2, we3, we4, we5,                                                                                    // writet to regfile
    input   logic [$clog2(FILE_SIZE)-1:0] waddr2, waddr3, waddr4, waddr5,
    input logic [31:0] wdata2, wdata3, wdata4, wdata5
);

logic [31:0] data[FILE_SIZE];
integer i;
integer otherI;

// assign predicted_jump_target = data[paddr_predict];

// Assiging Outputs for Resevoir queues
always_comb begin
    for (i = 0; i < NUM_EXEC_UNITS; ++i) begin
        pdata1[i] = data[paddr1[i]];
        pdata2[i] = data[paddr2[i]];


        // Forwarding
        // if (we && paddr1[i] == waddr) pdata1[i] = wdata;
        // if (we && paddr2[i] == waddr) pdata2[i] = wdata;

    end
end

// Writes to reg file
logic gated_clk0;
assign gated_clk0 = (clk & (rst | we0 | we1 || we2 || we3 || we4 || we5));
always_ff @(posedge gated_clk0) begin
    if (rst) begin
        for (otherI = 0; otherI < FILE_SIZE; ++otherI) begin
            data[otherI] <= 32'b0;
        end
    end
    else begin
        if (we0) begin
            data[waddr0] <= wdata0;
        end
        if (we1) begin
            data[waddr1] <= wdata1;
        end
        if (we2) begin
            data[waddr2] <= wdata2;
        end
        if (we3) begin
            data[waddr3] <= wdata3;
        end
        if (we4) begin
            data[waddr4] <= wdata4;
        end
        if (we5) begin
            data[waddr5] <= wdata5;
        end
    end
end

endmodule

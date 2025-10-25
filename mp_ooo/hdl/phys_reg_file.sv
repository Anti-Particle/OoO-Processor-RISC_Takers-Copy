module PRF
import rv32i_types::*;
# (
    parameter NUM_EXEC_UNITS = 4;
    parameter FILE_SIZE = 64;
)
(   
    input logic rst, clk,
    input logic [$clog2(FILE_SIZE)-1:0] paddr1[NUM_EXEC_UNITS], paddr2[NUM_EXEC_UNITS],                // comes from resevoir queues
    output logic [31:0] pdata1[NUM_EXEC_UNITS], pdata2[NUM_EXEC_UNITS],                                // goes to execute
    input logic we,                                                                                    // writet to regfile
    input   logic [$clog2(FILE_SIZE)-1:0] waddr,
    input logic [31:0] wdata
);

logic [31:0] data[FILE_SIZE];
integer i;


// Assiging Outputs for Resevoir queues
always_comb begin
    for (i = 0; i < NUM_EXEC_UNITS; ++i) begin
        pdata1[i] = data[paddr1[i]];
        pdata2[i] = data[paddr2[i]];


        // Forwarding
        if (paddr1[i] == waddr) pdata1[i] = wdata;
        if (paddr2[i] == waddr) pdata2[i] = wdata;

    end
end

// Writes to reg file
always_ff @(posedge clk) begin
    if (rst) begin
        for (i = 0; i < FILE_SIZE; ++i) begin
            v[i] <= 1'b0;
            data[i] <= 32'b0;
        end
    end
    else begin
        if (we) data[waddr] <= wdata;
    end
end

endmodule
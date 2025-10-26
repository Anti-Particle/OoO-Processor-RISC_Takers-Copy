module RAT
import rv32i_types::*;
# (
    parameter NUM_P_REG = 64;
    parameter NUM_A_REG = 32;
)
(   
    input logic rst, clk, rename_we, wb_we
    output logic pr1_r, pr2_r,
    input logic [$clog2(NUM_A_REG)-1:0] wb_rd_s,
    input logic [$clog2(NUM_P_REG)-1:0] wb_prd_s,
    input logic [$clog2(NUM_A_REG)-1:0] rs1_s, rs2_s, rd_s,  // comes from rename
    input logic [$clog2(NUM_P_REG)-1:0] prd_s,          // comes from rename
    output logic [$clog2(NUM_P_REG)-1:0] pr1_s, pr2_s   // To rename
);

logic ready[NUM_A_REG];
logic [6:0] paddr[NUM_A_REG];
integer i;

// Convert architectural registers to physical ones
always_comb begin
    pr1_s = paddr[rs1_s];
    pr2_s = paddr[rs2_s];
    pr1_r = ready[rs1_s];
    pr2_r = ready[rs2_s];
end


always_ff @(posedge clk) begin
    // On reset, assign architectural registers to physical ones in order
    if (rst) begin
        for (i = 0; i < NUM_A_REG; ++i) begin
            paddr[i] <= i;
        end
        for (i = 0; i < NUM_P_REG; ++i) begin
            ready[i] <= 1'b1;
        end
    end
    else begin
        // Writes destination register and de-asserts ready
        if (rename_we) begin
            ready[rd_s] <= 1'b0;
            paddr[rd_s] <= prd_s;
        end
        // If writeback architectural address's correspoding physical address hasn't changed
        if (wb_we) begin
            if (paddr[wb_rd_s] == wb_prd_s) ready[wb_rd_s] <= 1'b1;
        end
    end
end

endmodule
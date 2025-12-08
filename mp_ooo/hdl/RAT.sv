module RAT
import rv32i_types::*;
import centralized_params::*;
# (
    parameter NUM_P_REG = 64,
    parameter NUM_A_REG = 32
)
(   
    input logic rst, clk, rename_we0, rename_we1, wb_we0, wb_we1,wb_we2, wb_we3, wb_we4, wb_we5,
    output logic pr1_r0, pr2_r0,
    output logic pr1_r1, pr2_r1,
    input logic [$clog2(NUM_A_REG)-1:0] wb_rd_s0,
    input logic [$clog2(NUM_P_REG)-1:0] wb_prd_s0,
    input logic [$clog2(NUM_A_REG)-1:0] wb_rd_s1,
    input logic [$clog2(NUM_P_REG)-1:0] wb_prd_s1,
    input logic [$clog2(NUM_A_REG)-1:0] wb_rd_s2, wb_rd_s3, wb_rd_s4, wb_rd_s5,
    input logic [$clog2(NUM_P_REG)-1:0] wb_prd_s2, wb_prd_s3, wb_prd_s4, wb_prd_s5,
    input logic [$clog2(NUM_A_REG)-1:0] rs1_s0, rs2_s0, rd_s0,  // comes from rename
    input logic [$clog2(NUM_A_REG)-1:0] rs1_s1, rs2_s1, rd_s1,
    input logic [$clog2(NUM_P_REG)-1:0] prd_s0,          // comes from rename
    input logic [$clog2(NUM_P_REG)-1:0] prd_s1,
    output logic [$clog2(NUM_P_REG)-1:0] pr1_s0, pr2_s0,   // To rename
    output logic [$clog2(NUM_P_REG)-1:0] pr1_s1, pr2_s1,
    input logic [PADDR_WIDTH-1:0] rrat_data[32],
    input logic branch_mispredict

    // input logic [4:0] raddr_predict,
    // output logic [5:0] paddr_predict
);

logic ready[NUM_A_REG];
logic [$clog2(NUM_P_REG)-1:0] paddr[NUM_A_REG];
integer i;

// Convert architectural registers to physical ones
// always_comb begin
//     // using forwading logic
//     if(rs1_s == '0) begin
//         pr1_s = '0;
//         pr1_r = 1'b1;
//     end
//     else if(rs1_s == wb_rd_s) begin
//         pr1_s = wb_prd_s;
//         pr1_r = 1'b1;
//     end
//     else begin
//         pr1_s = paddr[rs1_s];
//         pr1_r = ready[rs1_s];
//     end
//     if(rs2_s == '0) begin
//         pr2_s = '0;
//         pr2_r = 1'b1;
//     end
//     else if(rs2_s == wb_rd_s) begin
//         pr2_s = wb_prd_s;
//         pr2_r = 1'b1;
//     end
//     else begin
//         pr2_s = paddr[rs2_s];
//         pr2_r = ready[rs2_s];
//     end
// end

// assign paddr_predict = paddr[raddr_predict];

always_comb begin
    // using forwading logic
    if(branch_mispredict) begin
        pr1_s0 = '0;
        pr1_r0 = '0;
    end
    else if(rs1_s0 == '0) begin
        pr1_s0 = '0;
        pr1_r0 = 1'b1;
    end
    else begin
        pr1_s0 = paddr[rs1_s0];
        pr1_r0 = ready[rs1_s0];
    end
    if(branch_mispredict) begin
        pr2_s0 = '0;
        pr2_r0 = '0;
    end
    else if(rs2_s0 == '0) begin
        pr2_s0 = '0;
        pr2_r0 = 1'b1;
    end
    else begin
        pr2_s0 = paddr[rs2_s0];
        pr2_r0 = ready[rs2_s0];
    end

    if(branch_mispredict) begin
        pr1_s1 = '0;
        pr1_r1 = '0;
    end
    else if(rs1_s1 == '0) begin
        pr1_s1 = '0;
        pr1_r1 = 1'b1;
    end
    else begin
        pr1_s1 = paddr[rs1_s1];
        pr1_r1 = ready[rs1_s1];
    end
    if(branch_mispredict) begin
        pr2_s1 = '0;
        pr2_r1 = '0;
    end
    else if(rs2_s1 == '0) begin
        pr2_s1 = '0;
        pr2_r1 = 1'b1;
    end
    else begin
        pr2_s1 = paddr[rs2_s1];
        pr2_r1 = ready[rs2_s1];
    end
end



always_ff @(posedge clk) begin
    // On reset, assign architectural registers to physical ones in order
    if (rst) begin
        for (i = 0; i < NUM_A_REG; ++i) begin
            // paddr[i] <= i[$clog2(NUM_P_REG)-1:0];
            paddr[0]  <= 6'd0;
            paddr[1]  <= 6'd1;
            paddr[2]  <= 6'd2; 
            paddr[3]  <= 6'd3;
            paddr[4]  <= 6'd4;
            paddr[5]  <= 6'd5;
            paddr[6]  <= 6'd6;
            paddr[7]  <= 6'd7;
            paddr[8]  <= 6'd8;
            paddr[9]  <= 6'd9;
            paddr[10] <= 6'd10;
            paddr[11] <= 6'd11;
            paddr[12] <= 6'd12;
            paddr[13] <= 6'd13;
            paddr[14] <= 6'd14;
            paddr[15] <= 6'd15;
            paddr[16] <= 6'd16;
            paddr[17] <= 6'd17;
            paddr[18] <= 6'd18;
            paddr[19] <= 6'd19;
            paddr[20] <= 6'd20;
            paddr[21] <= 6'd21;
            paddr[22] <= 6'd22;
            paddr[23] <= 6'd23;
            paddr[24] <= 6'd24;
            paddr[25] <= 6'd25;
            paddr[26] <= 6'd26;
            paddr[27] <= 6'd27;
            paddr[28] <= 6'd28;
            paddr[29] <= 6'd29;
            paddr[30] <= 6'd30;
            paddr[31] <= 6'd31;
            // To avoid lint error
        end
        for (i = 0; i < NUM_A_REG; ++i) begin
            ready[i] <= 1'b1;
        end
    end
    else if(branch_mispredict) begin
        paddr[0]  <= rrat_data[0];
        paddr[1]  <= rrat_data[1];
        paddr[2]  <= rrat_data[2];
        paddr[3]  <= rrat_data[3];
        paddr[4]  <= rrat_data[4];
        paddr[5]  <= rrat_data[5];
        paddr[6]  <= rrat_data[6];
        paddr[7]  <= rrat_data[7];
        paddr[8]  <= rrat_data[8];
        paddr[9]  <= rrat_data[9];
        paddr[10] <= rrat_data[10];
        paddr[11] <= rrat_data[11];
        paddr[12] <= rrat_data[12];
        paddr[13] <= rrat_data[13];
        paddr[14] <= rrat_data[14];
        paddr[15] <= rrat_data[15];
        paddr[16] <= rrat_data[16];
        paddr[17] <= rrat_data[17];
        paddr[18] <= rrat_data[18];
        paddr[19] <= rrat_data[19];
        paddr[20] <= rrat_data[20];
        paddr[21] <= rrat_data[21];
        paddr[22] <= rrat_data[22];
        paddr[23] <= rrat_data[23];
        paddr[24] <= rrat_data[24];
        paddr[25] <= rrat_data[25];
        paddr[26] <= rrat_data[26];
        paddr[27] <= rrat_data[27];
        paddr[28] <= rrat_data[28];
        paddr[29] <= rrat_data[29];
        paddr[30] <= rrat_data[30];
        paddr[31] <= rrat_data[31];

        for (i = 0; i < NUM_A_REG; ++i) begin
            ready[i] <= 1'b1;
        end
    end
    else begin
        // Writes destination register and de-asserts ready
        if (rename_we0 && !branch_mispredict && !(rename_we1 && rd_s0 == rd_s1)) begin
            ready[rd_s0] <= 1'b0;
            paddr[rd_s0] <= prd_s0;
        end
        if(rename_we1 && !branch_mispredict) begin
            ready[rd_s1] <= 1'b0;
            paddr[rd_s1] <= prd_s1;
        end
        // If writeback architectural address's correspoding physical address hasn't changed
        if (wb_we0 && !branch_mispredict) begin
            if (paddr[wb_rd_s0] == wb_prd_s0) begin
                // if(!rename_we || (rename_we && wb_rd_s != rd_s)) begin
                if((!rename_we0 || (rename_we0 && wb_rd_s0 != rd_s0)) && (!rename_we1 || (rename_we1 && wb_rd_s0 != rd_s1))) begin
                    ready[wb_rd_s0] <= 1'b1;
                end
            end
        end

        if (wb_we1 && !branch_mispredict) begin
            if (paddr[wb_rd_s1] == wb_prd_s1) begin
                // if(!rename_we || (rename_we && wb_rd_s != rd_s)) begin
                if((!rename_we0 || (rename_we0 && wb_rd_s1 != rd_s0)) && (!rename_we1 || (rename_we1 && wb_rd_s1 != rd_s1))) begin
                    ready[wb_rd_s1] <= 1'b1;
                end
            end
        end

        if (wb_we2 && !branch_mispredict) begin
            if (paddr[wb_rd_s2] == wb_prd_s2) begin
                // if(!rename_we || (rename_we && wb_rd_s != rd_s)) begin
                if((!rename_we0 || (rename_we0 && wb_rd_s2 != rd_s0)) && (!rename_we1 || (rename_we1 && wb_rd_s2 != rd_s1))) begin
                    ready[wb_rd_s2] <= 1'b1;
                end
            end
        end

        if (wb_we3 && !branch_mispredict) begin
            if (paddr[wb_rd_s3] == wb_prd_s3) begin
                // if(!rename_we || (rename_we && wb_rd_s != rd_s)) begin
                if((!rename_we0 || (rename_we0 && wb_rd_s3 != rd_s0)) && (!rename_we1 || (rename_we1 && wb_rd_s3 != rd_s1))) begin
                    ready[wb_rd_s3] <= 1'b1;
                end
            end
        end

        if (wb_we4 && !branch_mispredict) begin
            if (paddr[wb_rd_s4] == wb_prd_s4) begin
                // if(!rename_we || (rename_we && wb_rd_s != rd_s)) begin
                if((!rename_we0 || (rename_we0 && wb_rd_s4 != rd_s0)) && (!rename_we1 || (rename_we1 && wb_rd_s4 != rd_s1))) begin
                    ready[wb_rd_s4] <= 1'b1;
                end
            end
        end

        if (wb_we5 && !branch_mispredict) begin
            if (paddr[wb_rd_s5] == wb_prd_s5) begin
                // if(!rename_we || (rename_we && wb_rd_s != rd_s)) begin
                if((!rename_we0 || (rename_we0 && wb_rd_s5 != rd_s0)) && (!rename_we1 || (rename_we1 && wb_rd_s5 != rd_s1))) begin
                    ready[wb_rd_s5] <= 1'b1;
                end
            end
        end
    end
end

endmodule

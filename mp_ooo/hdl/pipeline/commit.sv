module commit
import rv32i_types::*;
import centralized_params::*;
(
    // Take in ROB from rob output
    input rob_type commit_rob_output0,
    input logic commit_rob_status0,
    input rob_type commit_rob_output1,
    input logic commit_rob_status1,
    output logic comm_rrat_valid0,
    output logic [PADDR_WIDTH-1:0] comm_rrat_pdest0,
    output logic [4:0] comm_rrat_rd0,
    output logic rrat_fl_valid0,
    output logic comm_rrat_valid1,
    output logic [PADDR_WIDTH-1:0] comm_rrat_pdest1,
    output logic [4:0] comm_rrat_rd1,
    output logic rrat_fl_valid1,
    output logic found_branch_mispredict,
    output logic  found_cbt_reg,
    input logic fl_full,
    input logic fl_almost_full,
    input logic branch_mispredict
    );

  always_comb begin
    comm_rrat_valid0 = '0;
    comm_rrat_pdest0 = '0;
    comm_rrat_rd0 = '0;
    rrat_fl_valid0 = '0;
    found_branch_mispredict = '0;
    comm_rrat_valid1 = '0;
    comm_rrat_pdest1 = '0;
    comm_rrat_rd1 = '0;
    rrat_fl_valid1 = '0;
    found_cbt_reg = '0;
    if(commit_rob_status0 && !fl_full && !branch_mispredict) begin
      comm_rrat_valid0 = 1'b1;
      comm_rrat_pdest0 = commit_rob_output0.pdest;
      comm_rrat_rd0 = commit_rob_output0.rd;
      rrat_fl_valid0 = 1'b1;
      found_branch_mispredict = commit_rob_output0.br_result;

      if(commit_rob_output0.opcode == op_br)
        found_branch_mispredict = commit_rob_output0.br_result != commit_rob_output0.branch_prediction;

      if(commit_rob_output0.br_result) begin
        found_cbt_reg = 1'b0;
      end
    end

    if(commit_rob_output1.opcode != op_br && commit_rob_output1.opcode != op_jal && commit_rob_output1.opcode != op_jalr && commit_rob_status1 && !fl_almost_full && !branch_mispredict && !found_branch_mispredict && !(commit_rob_status0 && commit_rob_output0.mem_wmask != 4'b0000)) begin
      comm_rrat_valid1 = 1'b1;
      comm_rrat_pdest1 = commit_rob_output1.pdest;
      comm_rrat_rd1 = commit_rob_output1.rd;
      rrat_fl_valid1 = 1'b1;
      // found_branch_mispredict = commit_rob_output1.br_result;
      if(commit_rob_output1.br_result) begin
        found_cbt_reg = 1'b1;
      end
    end

    // Need to hold comm_rob_output1 if comm_rob_output0 is a store instruction
  end
endmodule : commit

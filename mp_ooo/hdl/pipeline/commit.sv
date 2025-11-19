module commit
import rv32i_types::*;
import centralized_params::*;
(
    // Take in ROB from rob output
    input rob_type commit_rob_output,
    input logic commit_rob_status,
    output logic comm_rrat_valid,
    output logic [PADDR_WIDTH-1:0] comm_rrat_pdest,
    output logic [4:0] comm_rrat_rd,
    output logic rrat_fl_valid,
    output logic found_comm_branch_taken,
    input logic fl_full,
    input logic comm_branch_taken
    );

  always_comb begin
    comm_rrat_valid = '0;
    comm_rrat_pdest = '0;
    comm_rrat_rd = '0;
    rrat_fl_valid = '0;
    found_comm_branch_taken = '0;
    if(commit_rob_status && !fl_full && !comm_branch_taken) begin
        comm_rrat_valid = 1'b1;
        comm_rrat_pdest = commit_rob_output.pdest;
        comm_rrat_rd = commit_rob_output.rd;
        rrat_fl_valid = 1'b1;
        found_comm_branch_taken = commit_rob_output.br_result;
    end
  end
endmodule : commit

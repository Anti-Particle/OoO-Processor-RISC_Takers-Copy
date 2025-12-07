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
    input logic branch_mispredict,

    output logic        arch_push,
    output logic [31:0] arch_push_addr,
    output logic        arch_pop,
    input  logic        arch_empty,
    input  logic        arch_full,

    output logic        ras_mispredict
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

    arch_push = '0;
    arch_push_addr = '0;
    arch_pop = '0;
    ras_mispredict = '0;


    if(commit_rob_status0 && !fl_full && !branch_mispredict) begin
      comm_rrat_valid0 = 1'b1;
      comm_rrat_pdest0 = commit_rob_output0.pdest;
      comm_rrat_rd0 = commit_rob_output0.rd;
      rrat_fl_valid0 = 1'b1;
      found_branch_mispredict = commit_rob_output0.br_result;

      if(commit_rob_output0.opcode == op_br)
        found_branch_mispredict = commit_rob_output0.br_result != commit_rob_output0.branch_prediction;
      else if(commit_rob_output0.opcode == op_jalr)
        found_branch_mispredict = commit_rob_output0.br_result;

      if(commit_rob_output0.opcode == op_jalr) begin
        if((commit_rob_output0.instr[11:7] == 5'd1 || commit_rob_output0.instr[11:7] == 5'd5) && (commit_rob_output0.instr[19:15] != 5'd1 && commit_rob_output0.instr[19:15] != 5'd5) && !arch_full) begin // PUSH
          arch_push = 1'b1;
          arch_push_addr = commit_rob_output0.pc + 32'd4;
        end
        else if((commit_rob_output0.instr[11:7] != 5'd1 && commit_rob_output0.instr[11:7] != 5'd5) && (commit_rob_output0.instr[19:15] == 5'd1 || commit_rob_output0.instr[19:15] == 5'd5) && !arch_empty) begin // POP
          if(!found_branch_mispredict)
            arch_pop = 1'b1;
        end
        else if ((commit_rob_output0.instr[11:7] == 5'd1 || commit_rob_output0.instr[11:7] == 5'd5) && (commit_rob_output0.instr[19:15] == 5'd1 || commit_rob_output0.instr[19:15] == 5'd5)) begin
          if (commit_rob_output0.instr[11:7] == commit_rob_output0.instr[19:15] && !arch_full) begin // PUSH
            arch_push = 1'b1;
            arch_push_addr = commit_rob_output0.pc + 32'd4;
          end
          else if (!arch_empty) begin // POP, then PUSH
            if(!found_branch_mispredict) begin
              arch_pop = 1'b1;
              arch_push = 1'b1;
              arch_push_addr = commit_rob_output0.pc + 32'd4;
            end
          end
        end
      end
      else if(commit_rob_output0.opcode == op_jal) begin
        if((commit_rob_output0.instr[11:7] == 5'd1 || commit_rob_output0.instr[11:7] == 5'd5) && !arch_full) begin //CALL
          arch_push = 1'b1;
          arch_push_addr = commit_rob_output0.pc + 32'd4;
        end
      end

      if(commit_rob_output0.br_result) begin
        found_cbt_reg = 1'b0;
      end

      ras_mispredict = found_branch_mispredict; // && (commit_rob_output0.opcode == op_jalr || commit_rob_output0.opcode == op_jal);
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

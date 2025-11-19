module writeback
import rv32i_types::*;
import centralized_params::*;
(
  input ex_wb_t      ex_wb_reg,
  
  output logic [ROB_ADDR_WIDTH-1:0] wb_rob_index,  
  output logic wb_rob_status,
  output logic [PADDR_WIDTH-1:0] wb_rn_paddr,
  output logic [31:0] wb_rn_data,
  output logic [4:0] wb_rn_rd,
  output logic wb_rn_status,
  output rob_type wb_rob_data,
  output logic wb_branch_taken
);

  always_comb begin
    wb_rob_index = '0;
    wb_rob_status = '0;
    wb_rn_paddr = '0;
    wb_rn_data = '0;
    wb_rn_status = '0;
    wb_rn_rd = '0;
    wb_rob_data = '0;
    wb_branch_taken = '0;
    if(ex_wb_reg.valid) begin
        wb_rob_index = ex_wb_reg.rob_index;
        wb_rob_status = 1'b1;
        wb_rn_paddr = ex_wb_reg.pdest;
        wb_rn_data = ex_wb_reg.rd_v;
        if(ex_wb_reg.rd != 0) begin
          wb_rn_status = 1'b1;
        end
        wb_rn_rd = ex_wb_reg.rd;
        wb_branch_taken = ex_wb_reg.branch_taken;

        wb_rob_data.order = ex_wb_reg.order;
        wb_rob_data.instr = ex_wb_reg.instr;
        wb_rob_data.rs1_addr = ex_wb_reg.rs1_addr;
        wb_rob_data.rs2_addr = ex_wb_reg.rs2_addr;
        wb_rob_data.rs1_rdata = ex_wb_reg.rs1_rdata;
        wb_rob_data.rs2_rdata = ex_wb_reg.rs2_rdata;
        wb_rob_data.rd_wdata = ex_wb_reg.rd_v;
        wb_rob_data.pc = ex_wb_reg.pc;
        wb_rob_data.pc_next = ex_wb_reg.pc_next;
        wb_rob_data.commit = 1'b1;

        wb_rob_data.mem_addr = ex_wb_reg.mem_addr;
        wb_rob_data.mem_rmask = ex_wb_reg.mem_rmask;
        wb_rob_data.mem_wmask = ex_wb_reg.mem_wmask;
        wb_rob_data.mem_rdata = ex_wb_reg.mem_rdata;
        wb_rob_data.mem_wdata = ex_wb_reg.mem_wdata;
    end 
  end
endmodule : writeback

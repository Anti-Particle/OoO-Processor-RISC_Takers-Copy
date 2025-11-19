module writeback
import rv32i_types::*;
import centralized_params::*;
(
  input ex_wb_t      ex_wb_reg,
  
  output logic [ROB_ADDR_WIDTH-1:0] wb_rob_index,  
  output logic wb_rob_status,
  output logic [PADDR_WIDTH-1:0] wb_rd_paddr,
  output logic [31:0] wb_rd_data,
  output logic [4:0] wb_rd_rd,
  output logic wb_rd_status,
  output rob_type rvfi_signals,
  output logic wb_branch_taken
);

  always_comb begin
    wb_rob_index = '0;
    wb_rob_status = '0;
    wb_rd_paddr = '0;
    wb_rd_data = '0;
    wb_rd_status = '0;
    wb_rd_rd = '0;
    rvfi_signals = '0;
    wb_branch_taken = '0;
    if(ex_wb_reg.valid) begin
        wb_rob_index = ex_wb_reg.rob_index;
        wb_rob_status = 1'b1;
        wb_rd_paddr = ex_wb_reg.pdest;
        wb_rd_data = ex_wb_reg.rd_v;
        if(ex_wb_reg.rd != 0) begin
          wb_rd_status = 1'b1;
        end
        wb_rd_rd = ex_wb_reg.rd;
        wb_branch_taken = ex_wb_reg.branch_taken;

        rvfi_signals.order = ex_wb_reg.order;
        rvfi_signals.instr = ex_wb_reg.instr;
        rvfi_signals.rs1_addr = ex_wb_reg.rs1_addr;
        rvfi_signals.rs2_addr = ex_wb_reg.rs2_addr;
        rvfi_signals.rs1_rdata = ex_wb_reg.rs1_rdata;
        rvfi_signals.rs2_rdata = ex_wb_reg.rs2_rdata;
        rvfi_signals.rd_wdata = ex_wb_reg.rd_v;
        rvfi_signals.pc = ex_wb_reg.pc;
        rvfi_signals.pc_next = ex_wb_reg.pc_next;
        rvfi_signals.commit = 1'b1;

        rvfi_signals.mem_addr = ex_wb_reg.mem_addr;
        rvfi_signals.mem_rmask = ex_wb_reg.mem_rmask;
        rvfi_signals.mem_wmask = ex_wb_reg.mem_wmask;
        rvfi_signals.mem_rdata = ex_wb_reg.mem_rdata;
        rvfi_signals.mem_wdata = ex_wb_reg.mem_wdata;
    end 
  end
endmodule : writeback

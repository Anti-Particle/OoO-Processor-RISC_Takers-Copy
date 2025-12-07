module writeback
import rv32i_types::*;
import centralized_params::*;
(
  input ex_wb_t      ex_wb_reg,
  input ex_wb_t      alu_ex_wb_reg,

  output logic [ROB_ADDR_WIDTH-1:0] wb_rob_index0,  
  output logic wb_rob_status0,
  output logic [PADDR_WIDTH-1:0] wb_rn_paddr0,
  output logic [31:0] wb_rn_data0,
  output logic [4:0] wb_rn_rd0,
  output logic wb_rn_status0,
  output rob_type wb_rob_data0,
  output logic wb_branch_taken,

  // For ALU EX WB
  output logic [ROB_ADDR_WIDTH-1:0] wb_rob_index1,  
  output logic wb_rob_status1,
  output logic [PADDR_WIDTH-1:0] wb_rn_paddr1,
  output logic [31:0] wb_rn_data1,
  output logic [4:0] wb_rn_rd1,
  output logic wb_rn_status1,
  output rob_type wb_rob_data1
);

  always_comb begin
    wb_rob_index0 = '0;
    wb_rob_status0 = '0;
    wb_rn_paddr0 = '0;
    wb_rn_data0 = '0;
    wb_rn_status0 = '0;
    wb_rn_rd0 = '0;
    wb_rob_data0 = '0;
    wb_branch_taken = '0;
    if(ex_wb_reg.valid) begin
        wb_rob_index0 = ex_wb_reg.rob_index;
        wb_rob_status0 = 1'b1;
        wb_rn_paddr0 = ex_wb_reg.pdest;
        wb_rn_data0 = ex_wb_reg.rd_v;
        if (ex_wb_reg.instr[6:0] == op_jalr || ex_wb_reg.instr[6:0] == op_jal) wb_rn_data0 = ex_wb_reg.pc + 'd4; // Crutch Fix
        if(ex_wb_reg.rd != 0) begin
          wb_rn_status0 = 1'b1;
        end
        wb_rn_rd0 = ex_wb_reg.rd;
        wb_branch_taken = ex_wb_reg.branch_taken;

        wb_rob_data0.order = ex_wb_reg.order;
        wb_rob_data0.instr = ex_wb_reg.instr;
        wb_rob_data0.rs1_addr = ex_wb_reg.rs1_addr;
        wb_rob_data0.rs2_addr = ex_wb_reg.rs2_addr;
        wb_rob_data0.rs1_rdata = ex_wb_reg.rs1_rdata;
        wb_rob_data0.rs2_rdata = ex_wb_reg.rs2_rdata;
        wb_rob_data0.rd_wdata = ex_wb_reg.rd_v;
        if (ex_wb_reg.instr[6:0] == op_jalr || ex_wb_reg.instr[6:0] == op_jal) wb_rob_data0.rd_wdata = ex_wb_reg.pc + 'd4; // Crutch Fix
        wb_rob_data0.pc = ex_wb_reg.pc;
        wb_rob_data0.pc_next = ex_wb_reg.pc_next;
        wb_rob_data0.commit = 1'b1;

        wb_rob_data0.mem_addr = ex_wb_reg.mem_addr;
        wb_rob_data0.mem_rmask = ex_wb_reg.mem_rmask;
        wb_rob_data0.mem_wmask = ex_wb_reg.mem_wmask;
        wb_rob_data0.mem_rdata = ex_wb_reg.mem_rdata;
        wb_rob_data0.mem_wdata = ex_wb_reg.mem_wdata;

        wb_rob_data0.branch_prediction = ex_wb_reg.branch_prediction;
    end 
  end

  always_comb begin
    wb_rob_index1 = '0;
    wb_rob_status1 = '0;
    wb_rn_paddr1 = '0;
    wb_rn_data1 = '0;
    wb_rn_status1 = '0;
    wb_rn_rd1 = '0;
    wb_rob_data1 = '0;
    if(alu_ex_wb_reg.valid) begin
        wb_rob_index1 = alu_ex_wb_reg.rob_index;
        wb_rob_status1 = 1'b1;
        wb_rn_paddr1 = alu_ex_wb_reg.pdest;
        wb_rn_data1 = alu_ex_wb_reg.rd_v;
        if(alu_ex_wb_reg.rd != 0) begin
          wb_rn_status1 = 1'b1;
        end
        wb_rn_rd1 = alu_ex_wb_reg.rd;
        wb_rob_data1.order = alu_ex_wb_reg.order;
        wb_rob_data1.instr = alu_ex_wb_reg.instr;
        wb_rob_data1.rs1_addr = alu_ex_wb_reg.rs1_addr;
        wb_rob_data1.rs2_addr = alu_ex_wb_reg.rs2_addr;
        wb_rob_data1.rs1_rdata = alu_ex_wb_reg.rs1_rdata;
        wb_rob_data1.rs2_rdata = alu_ex_wb_reg.rs2_rdata;
        wb_rob_data1.rd_wdata = alu_ex_wb_reg.rd_v;
        wb_rob_data1.pc = alu_ex_wb_reg.pc;
        wb_rob_data1.pc_next = alu_ex_wb_reg.pc_next;
        wb_rob_data1.commit = 1'b1;

        wb_rob_data1.mem_addr = alu_ex_wb_reg.mem_addr;
        wb_rob_data1.mem_rmask = alu_ex_wb_reg.mem_rmask;
        wb_rob_data1.mem_wmask = alu_ex_wb_reg.mem_wmask;
        wb_rob_data1.mem_rdata = alu_ex_wb_reg.mem_rdata;
        wb_rob_data1.mem_wdata = alu_ex_wb_reg.mem_wdata;
    end 
  end
endmodule : writeback

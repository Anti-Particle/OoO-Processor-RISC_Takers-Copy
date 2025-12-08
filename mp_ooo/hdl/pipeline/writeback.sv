module writeback
import rv32i_types::*;
import centralized_params::*;
(
  input ex_wb_t alu_wb_reg0,
  input ex_wb_t alu_wb_reg1,
  input ex_wb_t mem_wb_reg,
  input ex_wb_t mul_wb_reg,
  input ex_wb_t div_wb_reg,
  input ex_wb_t br_cmp_wb_reg,

  input logic committing_dmem_write,

  // ALU WB reg 0
  output logic [ROB_ADDR_WIDTH-1:0] wb_rob_index0,  
  output logic wb_rob_status0,
  output logic [PADDR_WIDTH-1:0] wb_rn_paddr0,
  output logic [31:0] wb_rn_data0,
  output logic [4:0] wb_rn_rd0,
  output logic wb_rn_status0,
  output rob_type wb_rob_data0,

  // ALU WB reg 1
  output logic [ROB_ADDR_WIDTH-1:0] wb_rob_index1,  
  output logic wb_rob_status1,
  output logic [PADDR_WIDTH-1:0] wb_rn_paddr1,
  output logic [31:0] wb_rn_data1,
  output logic [4:0] wb_rn_rd1,
  output logic wb_rn_status1,
  output rob_type wb_rob_data1,

  // Mem wb reg
  output logic [ROB_ADDR_WIDTH-1:0] wb_rob_index2,  
  output logic wb_rob_status2,
  output logic [PADDR_WIDTH-1:0] wb_rn_paddr2,
  output logic [31:0] wb_rn_data2,
  output logic [4:0] wb_rn_rd2,
  output logic wb_rn_status2,
  output rob_type wb_rob_data2,

  // Mul wb reg
  output logic [ROB_ADDR_WIDTH-1:0] wb_rob_index3,  
  output logic wb_rob_status3,
  output logic [PADDR_WIDTH-1:0] wb_rn_paddr3,
  output logic [31:0] wb_rn_data3,
  output logic [4:0] wb_rn_rd3,
  output logic wb_rn_status3,
  output rob_type wb_rob_data3,

  // Div wb reg
  output logic [ROB_ADDR_WIDTH-1:0] wb_rob_index4,  
  output logic wb_rob_status4,
  output logic [PADDR_WIDTH-1:0] wb_rn_paddr4,
  output logic [31:0] wb_rn_data4,
  output logic [4:0] wb_rn_rd4,
  output logic wb_rn_status4,
  output rob_type wb_rob_data4,

  // Br cmp reg
  output logic [ROB_ADDR_WIDTH-1:0] wb_rob_index5,  
  output logic wb_rob_status5,
  output logic [PADDR_WIDTH-1:0] wb_rn_paddr5,
  output logic [31:0] wb_rn_data5,
  output logic [4:0] wb_rn_rd5,
  output logic wb_rn_status5,
  output rob_type wb_rob_data5,
  output logic wb_branch_taken
);

  always_comb begin
    wb_rob_index0 = '0;
    wb_rob_status0 = '0;
    wb_rn_paddr0 = '0;
    wb_rn_data0 = '0;
    wb_rn_status0 = '0;
    wb_rn_rd0 = '0;
    wb_rob_data0 = '0;
    if(alu_wb_reg0.valid) begin
        wb_rob_index0 = alu_wb_reg0.rob_index;
        wb_rob_status0 = 1'b1;
        wb_rn_paddr0 = alu_wb_reg0.pdest;
        wb_rn_data0 = alu_wb_reg0.rd_v;
        if(alu_wb_reg0.rd != 0) begin
          wb_rn_status0 = 1'b1;
        end
        wb_rn_rd0 = alu_wb_reg0.rd;

        wb_rob_data0.order = alu_wb_reg0.order;
        wb_rob_data0.instr = alu_wb_reg0.instr;
        wb_rob_data0.rs1_addr = alu_wb_reg0.rs1_addr;
        wb_rob_data0.rs2_addr = alu_wb_reg0.rs2_addr;
        wb_rob_data0.rs1_rdata = alu_wb_reg0.rs1_rdata;
        wb_rob_data0.rs2_rdata = alu_wb_reg0.rs2_rdata;
        wb_rob_data0.rd_wdata = alu_wb_reg0.rd_v;
        wb_rob_data0.pc = alu_wb_reg0.pc;
        wb_rob_data0.pc_next = alu_wb_reg0.pc_next;
        wb_rob_data0.commit = 1'b1;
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
    if(alu_wb_reg1.valid) begin
        wb_rob_index1 = alu_wb_reg1.rob_index;
        wb_rob_status1 = 1'b1;
        wb_rn_paddr1 = alu_wb_reg1.pdest;
        wb_rn_data1 = alu_wb_reg1.rd_v;
        if(alu_wb_reg1.rd != 0) begin
          wb_rn_status1 = 1'b1;
        end
        wb_rn_rd1 = alu_wb_reg1.rd;
        wb_rob_data1.order = alu_wb_reg1.order;
        wb_rob_data1.instr = alu_wb_reg1.instr;
        wb_rob_data1.rs1_addr = alu_wb_reg1.rs1_addr;
        wb_rob_data1.rs2_addr = alu_wb_reg1.rs2_addr;
        wb_rob_data1.rs1_rdata = alu_wb_reg1.rs1_rdata;
        wb_rob_data1.rs2_rdata = alu_wb_reg1.rs2_rdata;
        wb_rob_data1.rd_wdata = alu_wb_reg1.rd_v;
        wb_rob_data1.pc = alu_wb_reg1.pc;
        wb_rob_data1.pc_next = alu_wb_reg1.pc_next;
        wb_rob_data1.commit = 1'b1;
    end 
  end

always_comb begin
    wb_rob_index2 = '0;
    wb_rob_status2 = '0;
    wb_rn_paddr2 = '0;
    wb_rn_data2 = '0;
    wb_rn_status2 = '0;
    wb_rn_rd2 = '0;
    wb_rob_data2 = '0;
    if(mem_wb_reg.valid && !committing_dmem_write) begin
        wb_rob_index2 = mem_wb_reg.rob_index;
        wb_rob_status2 = 1'b1;
        wb_rn_paddr2 = mem_wb_reg.pdest;
        wb_rn_data2 = mem_wb_reg.rd_v;
        if(mem_wb_reg.rd != 0) begin
          wb_rn_status2 = 1'b1;
        end
        wb_rn_rd2 = mem_wb_reg.rd;
        wb_rob_data2.order = mem_wb_reg.order;
        wb_rob_data2.instr = mem_wb_reg.instr;
        wb_rob_data2.rs1_addr = mem_wb_reg.rs1_addr;
        wb_rob_data2.rs2_addr = mem_wb_reg.rs2_addr;
        wb_rob_data2.rs1_rdata = mem_wb_reg.rs1_rdata;
        wb_rob_data2.rs2_rdata = mem_wb_reg.rs2_rdata;
        wb_rob_data2.rd_wdata = mem_wb_reg.rd_v;
        wb_rob_data2.pc = mem_wb_reg.pc;
        wb_rob_data2.pc_next = mem_wb_reg.pc_next;
        wb_rob_data2.commit = 1'b1;

        wb_rob_data2.mem_addr = mem_wb_reg.mem_addr;
        wb_rob_data2.mem_rmask = mem_wb_reg.mem_rmask;
        wb_rob_data2.mem_wmask = mem_wb_reg.mem_wmask;
        wb_rob_data2.mem_rdata = mem_wb_reg.mem_rdata;
        wb_rob_data2.mem_wdata = mem_wb_reg.mem_wdata;

    end 
  end

  always_comb begin
    wb_rob_index3 = '0;
    wb_rob_status3 = '0;
    wb_rn_paddr3 = '0;
    wb_rn_data3 = '0;
    wb_rn_status3 = '0;
    wb_rn_rd3 = '0;
    wb_rob_data3 = '0;
    if(mul_wb_reg.valid) begin
        wb_rob_index3 = mul_wb_reg.rob_index;
        wb_rob_status3 = 1'b1;
        wb_rn_paddr3 = mul_wb_reg.pdest;
        wb_rn_data3 = mul_wb_reg.rd_v;
        if(mul_wb_reg.rd != 0) begin
          wb_rn_status3 = 1'b1;
        end
        wb_rn_rd3 = mul_wb_reg.rd;
        wb_rob_data3.order = mul_wb_reg.order;
        wb_rob_data3.instr = mul_wb_reg.instr;
        wb_rob_data3.rs1_addr = mul_wb_reg.rs1_addr;
        wb_rob_data3.rs2_addr = mul_wb_reg.rs2_addr;
        wb_rob_data3.rs1_rdata = mul_wb_reg.rs1_rdata;
        wb_rob_data3.rs2_rdata = mul_wb_reg.rs2_rdata;
        wb_rob_data3.rd_wdata = mul_wb_reg.rd_v;
        wb_rob_data3.pc = mul_wb_reg.pc;
        wb_rob_data3.pc_next = mul_wb_reg.pc_next;
        wb_rob_data3.commit = 1'b1;
    end 
  end

    always_comb begin
    wb_rob_index4 = '0;
    wb_rob_status4 = '0;
    wb_rn_paddr4 = '0;
    wb_rn_data4 = '0;
    wb_rn_status4 = '0;
    wb_rn_rd4 = '0;
    wb_rob_data4 = '0;
    if(div_wb_reg.valid) begin
        wb_rob_index4 = div_wb_reg.rob_index;
        wb_rob_status4 = 1'b1;
        wb_rn_paddr4 = div_wb_reg.pdest;
        wb_rn_data4 = div_wb_reg.rd_v;
        if(div_wb_reg.rd != 0) begin
          wb_rn_status4 = 1'b1;
        end
        wb_rn_rd4 = div_wb_reg.rd;
        wb_rob_data4.order = div_wb_reg.order;
        wb_rob_data4.instr = div_wb_reg.instr;
        wb_rob_data4.rs1_addr = div_wb_reg.rs1_addr;
        wb_rob_data4.rs2_addr = div_wb_reg.rs2_addr;
        wb_rob_data4.rs1_rdata = div_wb_reg.rs1_rdata;
        wb_rob_data4.rs2_rdata = div_wb_reg.rs2_rdata;
        wb_rob_data4.rd_wdata = div_wb_reg.rd_v;
        wb_rob_data4.pc = div_wb_reg.pc;
        wb_rob_data4.pc_next = div_wb_reg.pc_next;
        wb_rob_data4.commit = 1'b1;
    end 
  end

  always_comb begin
    wb_rob_index5 = '0;
    wb_rob_status5 = '0;
    wb_rn_paddr5 = '0;
    wb_rn_data5 = '0;
    wb_rn_status5 = '0;
    wb_rn_rd5 = '0;
    wb_rob_data5 = '0;
    wb_branch_taken = '0;
    if(br_cmp_wb_reg.valid) begin
        wb_rob_index5 = br_cmp_wb_reg.rob_index;
        wb_rob_status5 = 1'b1;
        wb_rn_paddr5 = br_cmp_wb_reg.pdest;
        wb_rn_data5 = br_cmp_wb_reg.rd_v;
        if (br_cmp_wb_reg.instr[6:0] == op_jalr || br_cmp_wb_reg.instr[6:0] == op_jal) wb_rn_data5 = br_cmp_wb_reg.pc + 'd4;
        if(br_cmp_wb_reg.rd != 0) begin
          wb_rn_status5 = 1'b1;
        end
        wb_branch_taken = br_cmp_wb_reg.branch_taken;
        wb_rn_rd5 = br_cmp_wb_reg.rd;
        wb_rob_data5.order = br_cmp_wb_reg.order;
        wb_rob_data5.instr = br_cmp_wb_reg.instr;
        wb_rob_data5.rs1_addr = br_cmp_wb_reg.rs1_addr;
        wb_rob_data5.rs2_addr = br_cmp_wb_reg.rs2_addr;
        wb_rob_data5.rs1_rdata = br_cmp_wb_reg.rs1_rdata;
        wb_rob_data5.rs2_rdata = br_cmp_wb_reg.rs2_rdata;
        wb_rob_data5.rd_wdata = br_cmp_wb_reg.rd_v;
        wb_rob_data5.pc = br_cmp_wb_reg.pc;
        wb_rob_data5.pc_next = br_cmp_wb_reg.pc_next;
        wb_rob_data5.commit = 1'b1;
        if (br_cmp_wb_reg.instr[6:0] == op_jalr || br_cmp_wb_reg.instr[6:0] == op_jal) wb_rob_data5.rd_wdata = br_cmp_wb_reg.pc + 'd4; // Crutch Fix

        wb_rob_data5.branch_prediction = br_cmp_wb_reg.branch_prediction;
    end 
  end
endmodule : writeback

module issue
import centralized_params::*;
import rv32i_types::*;
(
  input  rn_is_t   rn_is_in0,
  input  rn_is_t   rn_is_in1,

  output logic                         alu1_rsqueue_we0,
  output logic [ALU1_RES_Q_WIDTH-1:0]  alu1_rsqueue_wdata0,
  output logic                         alu1_rsqueue_we1,
  output logic [ALU1_RES_Q_WIDTH-1:0]  alu1_rsqueue_wdata1,
  input  logic                         alu1_rsqueue_full,
  input  logic                         alu1_rsqueue_almost_full,

  output logic                         mul1_rsqueue_we0,
  output logic [MUL1_RES_Q_WIDTH-1:0]  mul1_rsqueue_wdata0,
  output logic                         mul1_rsqueue_we1,
  output logic [MUL1_RES_Q_WIDTH-1:0]  mul1_rsqueue_wdata1,
  input  logic                         mul1_rsqueue_full,
  input  logic                         mul1_rsqueue_almost_full,

  output logic                         div1_rsqueue_we0,
  output logic [DIV1_RES_Q_WIDTH-1:0]  div1_rsqueue_wdata0,
  output logic                         div1_rsqueue_we1,
  output logic [DIV1_RES_Q_WIDTH-1:0]  div1_rsqueue_wdata1,
  input  logic                         div1_rsqueue_full,
  input  logic                         div1_rsqueue_almost_full,

  output logic                         br1_rsqueue_we0,
  output logic [BR1_RES_Q_WIDTH-1:0]   br1_rsqueue_wdata0,
  output logic                         br1_rsqueue_we1,
  output logic [BR1_RES_Q_WIDTH-1:0]   br1_rsqueue_wdata1,
  input  logic                         br1_rsqueue_full,
  input  logic                         br1_rsqueue_almost_full,

  output logic                         mem1_rsqueue_we0,
  output logic [MEM1_RES_Q_WIDTH-1:0]  mem1_rsqueue_wdata0,
  output logic                         mem1_rsqueue_we1,
  output logic [MEM1_RES_Q_WIDTH-1:0]  mem1_rsqueue_wdata1,
  input  logic                         mem1_rsqueue_full,
  input  logic                         mem1_rsqueue_almost_full,

  output logic     issue_stall,

  input logic wb_rn_status0,
  input logic [PADDR_WIDTH-1:0] wb_rn_paddr0,
  input logic wb_rn_status1,
  input logic [PADDR_WIDTH-1:0] wb_rn_paddr1,
  input logic wb_rn_status2,wb_rn_status3, wb_rn_status4, wb_rn_status5,
  input logic [PADDR_WIDTH-1:0] wb_rn_paddr2, wb_rn_paddr3, wb_rn_paddr4, wb_rn_paddr5
  
);

  logic  lui_operation0;
  logic  auipc_operation0;
  logic  reg_operation0;
  logic  imm_operation0;
  logic  arithmetic_operation0;
  logic  regular_alu_operation0;
  logic  sub_sra_operation0;
  logic  mult_div_operation0;
  logic  store_operation0;
  logic  load_operation0;
  logic  jal_operation0;
  logic  jalr_operation0;
  logic  br_operation0;

  logic  lui_operation1;
  logic  auipc_operation1;
  logic  reg_operation1;
  logic  imm_operation1;
  logic  arithmetic_operation1;
  logic  regular_alu_operation1;
  logic  sub_sra_operation1;
  logic  mult_div_operation1;
  logic  store_operation1;
  logic  load_operation1;
  logic  jal_operation1;
  logic  jalr_operation1;
  logic  br_operation1;
  
  assign lui_operation0         = rn_is_in0.opcode == op_lui;
  assign auipc_operation0       = rn_is_in0.opcode == op_auipc;
  assign reg_operation0         = rn_is_in0.opcode == op_reg;
  assign imm_operation0         = rn_is_in0.opcode == op_imm;
  assign arithmetic_operation0  = reg_operation0 || imm_operation0;
  assign regular_alu_operation0 = rn_is_in0.funct7 == base_f7;
  assign sub_sra_operation0     = rn_is_in0.funct7 == sub_sra_f7;
  assign mult_div_operation0    = rn_is_in0.funct7 == mul_div_f7;
  assign store_operation0       = rn_is_in0.opcode == op_store;
  assign load_operation0        = rn_is_in0.opcode == op_load;
  assign jal_operation0         = rn_is_in0.opcode == op_jal;
  assign jalr_operation0         = rn_is_in0.opcode == op_jalr;
  assign br_operation0         = rn_is_in0.opcode == op_br;

  assign lui_operation1         = rn_is_in1.opcode == op_lui;
  assign auipc_operation1       = rn_is_in1.opcode == op_auipc;
  assign reg_operation1         = rn_is_in1.opcode == op_reg;
  assign imm_operation1         = rn_is_in1.opcode == op_imm;
  assign arithmetic_operation1  = reg_operation1 || imm_operation1;
  assign regular_alu_operation1 = rn_is_in1.funct7 == base_f7;
  assign sub_sra_operation1     = rn_is_in1.funct7 == sub_sra_f7;
  assign mult_div_operation1    = rn_is_in1.funct7 == mul_div_f7;
  assign store_operation1       = rn_is_in1.opcode == op_store;
  assign load_operation1        = rn_is_in1.opcode == op_load;
  assign jal_operation1         = rn_is_in1.opcode == op_jal;
  assign jalr_operation1         = rn_is_in1.opcode == op_jalr;
  assign br_operation1         = rn_is_in1.opcode == op_br;

  alu_transaction_t    alu_transaction0;
  mul_transaction_t    mul_transaction0;
  div_transaction_t    div_transaction0;
  br_cmp_transaction_t br_cmp_transaction0;
  mem_transaction_t    mem_transaction0;

  alu_transaction_t    alu_transaction1;
  mul_transaction_t    mul_transaction1;
  div_transaction_t    div_transaction1;
  br_cmp_transaction_t br_cmp_transaction1;
  mem_transaction_t    mem_transaction1;

  //assign issue_stall = alu1_rsqueue_full | mul1_rsqueue_full | div1_rsqueue_full | br1_rsqueue_full;

  // Just to get rid of lint warning for now
  logic temp;
  assign temp = br1_rsqueue_full;

  logic  alu_stall0;
  logic  mul_stall0;
  logic  div_stall0;
  logic  br_stall0;
  logic  mem_stall0;

  logic  alu_stall1;
  logic  mul_stall1;
  logic  div_stall1;
  logic  br_stall1;
  logic  mem_stall1;

  //can be optimized if compared individual bits of opcode

  instr_t instruction_to_push0;
  instr_t instruction_to_push1;

  
  always_comb begin
    alu1_rsqueue_we0    = '0;
    mul1_rsqueue_we0    = '0;
    div1_rsqueue_we0    = '0;
    br1_rsqueue_we0     = '0;
    br1_rsqueue_wdata0  = '0;
    mem1_rsqueue_we0    = '0;

    alu_transaction0    = '0;
    mul_transaction0    = '0;
    div_transaction0    = '0;
    br_cmp_transaction0 = '0;
    mem_transaction0    = '0;

    instruction_to_push0 = '0;


    if(lui_operation0) begin   //LUI

      alu_transaction0.valid           = 1'b1;
      alu_transaction0.rs1_ready       = 1'b1;
      alu_transaction0.rs2_ready       = 1'b1;
      alu_transaction0.paddr1          = '0;
      alu_transaction0.paddr2_exists   = 1'b0;
      alu_transaction0.paddr2          = '0;
      
      alu_transaction0.alu_operation   = '0;
      alu_transaction0.pdest           = rn_is_in0.pdest;
      alu_transaction0.rd_addr         = rn_is_in0.rd;
      alu_transaction0.is_alu_imm      = 1'b0;
      alu_transaction0.alu_t_imm       = rn_is_in0.imm[31:12];
      alu_transaction0.is_auipc        = 1'b0;
      alu_transaction0.is_lui          = 1'b1;
      alu_transaction0.rob_index       = rn_is_in0.rob_index;
      // alu_transaction1.pc              = '0;

      alu_transaction0.order = rn_is_in0.order;
      alu_transaction0.instr = rn_is_in0.instr;
      alu_transaction0.rs1_addr = rn_is_in0.rs1;
      alu_transaction0.rs2_addr = rn_is_in0.rs2;
      alu_transaction0.pc = rn_is_in0.pc;
      alu_transaction0.pc_next = rn_is_in0.pc_next;
    end
    else if(auipc_operation0) begin  //AUIPC

      alu_transaction0.valid           = 1'b1;
      alu_transaction0.rs1_ready       = 1'b1;
      alu_transaction0.rs2_ready       = 1'b1;
      alu_transaction0.paddr1          = '0;
      alu_transaction0.paddr2_exists   = 1'b0;
      alu_transaction0.paddr2          = '0;

      alu_transaction0.alu_operation   = '0;
      alu_transaction0.pdest           = rn_is_in0.pdest;
      alu_transaction0.rd_addr         = rn_is_in0.rd;
      alu_transaction0.is_alu_imm      = 1'b0;
      alu_transaction0.alu_t_imm       = rn_is_in0.imm[31:12];
      alu_transaction0.is_auipc        = 1'b1;
      alu_transaction0.is_lui          = 1'b0;
      alu_transaction0.rob_index       = rn_is_in0.rob_index;
      alu_transaction0.pc              = rn_is_in0.pc;

      alu_transaction0.order = rn_is_in0.order;
      alu_transaction0.instr = rn_is_in0.instr;
      alu_transaction0.rs1_addr = rn_is_in0.rs1;
      alu_transaction0.rs2_addr = rn_is_in0.rs2;
      alu_transaction0.pc = rn_is_in0.pc;
      alu_transaction0.pc_next = rn_is_in0.pc_next;
    end
    else if(imm_operation0) begin
      unique case(rn_is_in0.funct3)
        add: begin   //ADDI
          alu_transaction0.valid           = 1'b1;
          alu_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          alu_transaction0.rs2_ready       = 1'b1;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          alu_transaction0.paddr1          = rn_is_in0.paddr1;
          alu_transaction0.paddr2_exists   = 1'b0;
          alu_transaction0.paddr2          = '0;

          alu_transaction0.alu_operation   = alu_add;
          alu_transaction0.pdest           = rn_is_in0.pdest;
          alu_transaction0.rd_addr         = rn_is_in0.rd;
          alu_transaction0.is_alu_imm      = 1'b1;
          alu_transaction0.alu_t_imm[11:0] = rn_is_in0.imm[11:0];
          alu_transaction0.is_auipc        = 1'b0;
          alu_transaction0.is_lui          = 1'b0;
          alu_transaction0.rob_index       = rn_is_in0.rob_index;
          // alu_transaction1.pc              = '0;

          alu_transaction0.order = rn_is_in0.order;
          alu_transaction0.instr = rn_is_in0.instr;
          alu_transaction0.rs1_addr = rn_is_in0.rs1;
          alu_transaction0.rs2_addr = rn_is_in0.rs2;
          alu_transaction0.pc = rn_is_in0.pc;
          alu_transaction0.pc_next = rn_is_in0.pc_next;
        end
        sll: begin   //SLLI

          alu_transaction0.valid           = 1'b1;
          alu_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          alu_transaction0.rs2_ready       = 1'b1;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          alu_transaction0.paddr1          = rn_is_in0.paddr1;
          alu_transaction0.paddr2_exists   = 1'b0;
          alu_transaction0.paddr2          = '0;

          alu_transaction0.alu_operation   = alu_sll;
          alu_transaction0.pdest           = rn_is_in0.pdest;
          alu_transaction0.rd_addr         = rn_is_in0.rd;
          alu_transaction0.is_alu_imm      = 1'b1;
          alu_transaction0.alu_t_imm[11:0] = rn_is_in0.imm[11:0];
          alu_transaction0.is_auipc        = 1'b0;
          alu_transaction0.is_lui          = 1'b0;
          alu_transaction0.rob_index       = rn_is_in0.rob_index;
          // alu_transaction1.pc              = '0;

          alu_transaction0.order = rn_is_in0.order;
          alu_transaction0.instr = rn_is_in0.instr;
          alu_transaction0.rs1_addr = rn_is_in0.rs1;
          alu_transaction0.rs2_addr = rn_is_in0.rs2;
          alu_transaction0.pc = rn_is_in0.pc;
          alu_transaction0.pc_next = rn_is_in0.pc_next;
        end
        sr: begin   //SRLI,//SRAI

          alu_transaction0.valid           = 1'b1;
          alu_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          alu_transaction0.rs2_ready       = 1'b1;
          alu_transaction0.paddr1          = rn_is_in0.paddr1;
          alu_transaction0.paddr2_exists   = 1'b0;
          alu_transaction0.paddr2          = '0;
          
          alu_transaction0.pdest           = rn_is_in0.pdest;
          alu_transaction0.rd_addr         = rn_is_in0.rd;
          alu_transaction0.is_alu_imm      = 1'b1;
          alu_transaction0.alu_t_imm[4:0] = rn_is_in0.imm[4:0];
          alu_transaction0.is_auipc        = 1'b0;
          alu_transaction0.is_lui          = 1'b0;
          alu_transaction0.rob_index       = rn_is_in0.rob_index;
          // alu_transaction1.pc              = '0;

          if(rn_is_in0.funct7 == sub_sra_f7) //SRAI
            alu_transaction0.alu_operation   = alu_sra;
          else                              //SRLI
            alu_transaction0.alu_operation   = alu_srl;

          alu_transaction0.order = rn_is_in0.order;
          alu_transaction0.instr = rn_is_in0.instr;
          alu_transaction0.rs1_addr = rn_is_in0.rs1;
          alu_transaction0.rs2_addr = rn_is_in0.rs2;
          alu_transaction0.pc = rn_is_in0.pc;
          alu_transaction0.pc_next = rn_is_in0.pc_next;     
        end
        axor: begin   //XORI
          alu_transaction0.valid           = 1'b1;
          alu_transaction0.alu_operation   = alu_xor;
          alu_transaction0.paddr1          = rn_is_in0.paddr1;
          alu_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          alu_transaction0.paddr2          = '0;
          alu_transaction0.pdest           = rn_is_in0.pdest;
          alu_transaction0.rd_addr         = rn_is_in0.rd;
          alu_transaction0.is_alu_imm      = 1'b1;
          alu_transaction0.alu_t_imm[11:0] = rn_is_in0.imm[11:0];
          alu_transaction0.is_auipc        = 1'b0;
          alu_transaction0.is_lui          = 1'b0;
          alu_transaction0.rob_index       = rn_is_in0.rob_index;
          // alu_transaction1.pc              = '0;

          alu_transaction0.order = rn_is_in0.order;
          alu_transaction0.instr = rn_is_in0.instr;
          alu_transaction0.rs1_addr = rn_is_in0.rs1;
          alu_transaction0.rs2_addr = rn_is_in0.rs2;
          alu_transaction0.pc = rn_is_in0.pc;
          alu_transaction0.pc_next = rn_is_in0.pc_next;
        end
        aor: begin   //ORI

          alu_transaction0.valid           = 1'b1;
          alu_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          alu_transaction0.rs2_ready       = 1'b1;
          alu_transaction0.paddr1          = rn_is_in0.paddr1;
          alu_transaction0.paddr2_exists   = 1'b0;
          alu_transaction0.paddr2          = '0;

          alu_transaction0.alu_operation   = alu_or;
          alu_transaction0.pdest           = rn_is_in0.pdest;
          alu_transaction0.rd_addr         = rn_is_in0.rd;
          alu_transaction0.is_alu_imm      = 1'b1;
          alu_transaction0.alu_t_imm[11:0] = rn_is_in0.imm[11:0];
          alu_transaction0.is_auipc        = 1'b0;
          alu_transaction0.is_lui          = 1'b0;
          alu_transaction0.rob_index       = rn_is_in0.rob_index;
          // alu_transaction1.pc              = '0;

          alu_transaction0.order = rn_is_in0.order;
          alu_transaction0.instr = rn_is_in0.instr;
          alu_transaction0.rs1_addr = rn_is_in0.rs1;
          alu_transaction0.rs2_addr = rn_is_in0.rs2;
          alu_transaction0.pc = rn_is_in0.pc;
          alu_transaction0.pc_next = rn_is_in0.pc_next;
        end
        aand: begin   //ANDI

          alu_transaction0.valid           = 1'b1;
          alu_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          alu_transaction0.rs2_ready       = 1'b1;
          alu_transaction0.paddr1          = rn_is_in0.paddr1;
          alu_transaction0.paddr2_exists   = 1'b0;
          alu_transaction0.paddr2          = '0;

          alu_transaction0.alu_operation   = alu_and;
          alu_transaction0.pdest           = rn_is_in0.pdest;
          alu_transaction0.rd_addr         = rn_is_in0.rd;
          alu_transaction0.is_alu_imm      = 1'b1;
          alu_transaction0.alu_t_imm[11:0] = rn_is_in0.imm[11:0];
          alu_transaction0.is_auipc        = 1'b0;
          alu_transaction0.is_lui          = 1'b0;
          alu_transaction0.rob_index       = rn_is_in0.rob_index;
          // alu_transaction1.pc              = '0;

          alu_transaction0.order = rn_is_in0.order;
          alu_transaction0.instr = rn_is_in0.instr;
          alu_transaction0.rs1_addr = rn_is_in0.rs1;
          alu_transaction0.rs2_addr = rn_is_in0.rs2;
          alu_transaction0.pc = rn_is_in0.pc;
          alu_transaction0.pc_next = rn_is_in0.pc_next;
        end
        slt: begin   //SLTI

          br_cmp_transaction0.valid            = 1'b1;
          br_cmp_transaction0.rs1_ready        = rn_is_in0.paddr1_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          br_cmp_transaction0.rs2_ready        = 1'b1;
          br_cmp_transaction0.paddr1           = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2_exists    = 1'b0;
          br_cmp_transaction0.paddr2           = '0;

          br_cmp_transaction0.is_branch        = 1'b0; //cmp
          br_cmp_transaction0.slt_type         = slti_oper;
          br_cmp_transaction0.cmp_operation    = blt;
          br_cmp_transaction0.paddr1           = rn_is_in0.paddr1;

          br_cmp_transaction0.paddr2           = '0;
          br_cmp_transaction0.br_cmp_imm[11:0] = rn_is_in0.imm[11:0];
          br_cmp_transaction0.pdest            = rn_is_in0.pdest;
          br_cmp_transaction0.rd_addr          = rn_is_in0.rd;
          br_cmp_transaction0.rob_index        = rn_is_in0.rob_index;

          br_cmp_transaction0.order = rn_is_in0.order;
          br_cmp_transaction0.instr = rn_is_in0.instr;
          br_cmp_transaction0.rs1_addr = rn_is_in0.rs1;
          br_cmp_transaction0.rs2_addr = rn_is_in0.rs2;
          br_cmp_transaction0.pc = rn_is_in0.pc;
          br_cmp_transaction0.pc_next = rn_is_in0.pc_next;
        end
        sltu: begin   //SLTIU

          br_cmp_transaction0.valid            = 1'b1;
          br_cmp_transaction0.rs1_ready        = rn_is_in0.paddr1_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          br_cmp_transaction0.rs2_ready        = 1'b1;
          br_cmp_transaction0.paddr1           = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2_exists    = 1'b0;
          br_cmp_transaction0.paddr2           = '0;

          br_cmp_transaction0.is_branch        = 1'b0; //cmp
          br_cmp_transaction0.slt_type         = sltiu_oper;
          br_cmp_transaction0.cmp_operation    = bltu;
          br_cmp_transaction0.paddr1           = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2           = '0;
          br_cmp_transaction0.br_cmp_imm[11:0] = rn_is_in0.imm[11:0];
          br_cmp_transaction0.pdest            = rn_is_in0.pdest;
          br_cmp_transaction0.rd_addr             = rn_is_in0.rd;
          br_cmp_transaction0.rob_index       = rn_is_in0.rob_index;

          br_cmp_transaction0.order = rn_is_in0.order;
          br_cmp_transaction0.instr = rn_is_in0.instr;
          br_cmp_transaction0.rs1_addr = rn_is_in0.rs1;
          br_cmp_transaction0.rs2_addr = rn_is_in0.rs2;
          br_cmp_transaction0.pc = rn_is_in0.pc;
          br_cmp_transaction0.pc_next = rn_is_in0.pc_next;
        end
        default: begin   //INVALID
          alu_transaction0.valid    = 1'b0;
          mul_transaction0.valid    = 1'b0;
          div_transaction0.valid    = 1'b0;
          br_cmp_transaction0.valid = 1'b0;
        end
      endcase
    end
    else if(reg_operation0) begin
      unique case({rn_is_in0.funct3, rn_is_in0.funct7})
        {add, base_f7}: begin   //ADD

          alu_transaction0.valid           = 1'b1;
          alu_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          alu_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          alu_transaction0.paddr1          = rn_is_in0.paddr1;
          alu_transaction0.paddr2_exists   = 1'b1;
          alu_transaction0.paddr2          = rn_is_in0.paddr2;

          alu_transaction0.alu_operation = alu_add;
          alu_transaction0.pdest         = rn_is_in0.pdest;
          alu_transaction0.rd_addr       = rn_is_in0.rd;
          alu_transaction0.is_alu_imm    = 1'b0;
          alu_transaction0.alu_t_imm     = '0;
          alu_transaction0.is_auipc      = 1'b0;
          alu_transaction0.is_lui        = 1'b0;
          alu_transaction0.rob_index     = rn_is_in0.rob_index;
          // alu_transaction1.pc            = '0;

          alu_transaction0.order = rn_is_in0.order;
          alu_transaction0.instr = rn_is_in0.instr;
          alu_transaction0.rs1_addr = rn_is_in0.rs1;
          alu_transaction0.rs2_addr = rn_is_in0.rs2;
          alu_transaction0.pc = rn_is_in0.pc;
          alu_transaction0.pc_next = rn_is_in0.pc_next;
        end
        {add, sub_sra_f7}: begin   //SUB

          alu_transaction0.valid           = 1'b1;
          alu_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          alu_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          alu_transaction0.paddr1          = rn_is_in0.paddr1;
          alu_transaction0.paddr2_exists   = 1'b1;
          alu_transaction0.paddr2          = rn_is_in0.paddr2;
          
          alu_transaction0.alu_operation = alu_sub;
          alu_transaction0.pdest         = rn_is_in0.pdest;
          alu_transaction0.rd_addr       = rn_is_in0.rd;
          alu_transaction0.is_alu_imm    = 1'b0;
          alu_transaction0.alu_t_imm     = '0;
          alu_transaction0.is_auipc      = 1'b0;
          alu_transaction0.is_lui        = 1'b0;
          alu_transaction0.rob_index     = rn_is_in0.rob_index;
          // alu_transaction1.pc            = '0;

          alu_transaction0.order = rn_is_in0.order;
          alu_transaction0.instr = rn_is_in0.instr;
          alu_transaction0.rs1_addr = rn_is_in0.rs1;
          alu_transaction0.rs2_addr = rn_is_in0.rs2;
          alu_transaction0.pc = rn_is_in0.pc;
          alu_transaction0.pc_next = rn_is_in0.pc_next;
        end
        {sll, base_f7}: begin   //SLL

          alu_transaction0.valid           = 1'b1;
          alu_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          alu_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          alu_transaction0.paddr1          = rn_is_in0.paddr1;
          alu_transaction0.paddr2_exists   = 1'b1;
          alu_transaction0.paddr2          = rn_is_in0.paddr2;

          alu_transaction0.alu_operation = alu_sll;
          alu_transaction0.pdest         = rn_is_in0.pdest;
          alu_transaction0.rd_addr       = rn_is_in0.rd;
          alu_transaction0.is_alu_imm    = 1'b0;
          alu_transaction0.alu_t_imm     = '0;
          alu_transaction0.is_auipc      = 1'b0;
          alu_transaction0.is_lui        = 1'b0;
          alu_transaction0.rob_index     = rn_is_in0.rob_index;
          // alu_transaction1.pc            = '0;

          alu_transaction0.order = rn_is_in0.order;
          alu_transaction0.instr = rn_is_in0.instr;
          alu_transaction0.rs1_addr = rn_is_in0.rs1;
          alu_transaction0.rs2_addr = rn_is_in0.rs2;
          alu_transaction0.pc = rn_is_in0.pc;
          alu_transaction0.pc_next = rn_is_in0.pc_next;
        end
        {sr, base_f7}: begin   //SRL

          alu_transaction0.valid           = 1'b1;
          alu_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          alu_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          alu_transaction0.paddr1          = rn_is_in0.paddr1;
          alu_transaction0.paddr2_exists   = 1'b1;
          alu_transaction0.paddr2          = rn_is_in0.paddr2;

          alu_transaction0.alu_operation = alu_srl;
          alu_transaction0.pdest         = rn_is_in0.pdest;
          alu_transaction0.rd_addr       = rn_is_in0.rd;
          alu_transaction0.is_alu_imm    = 1'b0;
          alu_transaction0.alu_t_imm     = '0;
          alu_transaction0.is_auipc      = 1'b0;
          alu_transaction0.is_lui        = 1'b0;
          alu_transaction0.rob_index     = rn_is_in0.rob_index;
          // alu_transaction1.pc            = '0;

          alu_transaction0.order = rn_is_in0.order;
          alu_transaction0.instr = rn_is_in0.instr;
          alu_transaction0.rs1_addr = rn_is_in0.rs1;
          alu_transaction0.rs2_addr = rn_is_in0.rs2;
          alu_transaction0.pc = rn_is_in0.pc;
         alu_transaction0.pc_next = rn_is_in0.pc_next;
        end
        {sr, sub_sra_f7}: begin   //SRA

          alu_transaction0.valid           = 1'b1;
          alu_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          alu_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          alu_transaction0.paddr1          = rn_is_in0.paddr1;
          alu_transaction0.paddr2_exists   = 1'b1;
          alu_transaction0.paddr2          = rn_is_in0.paddr2;

          alu_transaction0.alu_operation = alu_sra;
          alu_transaction0.pdest         = rn_is_in0.pdest;
          alu_transaction0.rd_addr       = rn_is_in0.rd;
          alu_transaction0.is_alu_imm    = 1'b0;
          alu_transaction0.alu_t_imm     = '0;
          alu_transaction0.is_auipc      = 1'b0;
          alu_transaction0.is_lui        = 1'b0;
          alu_transaction0.rob_index     = rn_is_in0.rob_index;
          // alu_transaction1.pc            = '0;

          alu_transaction0.order = rn_is_in0.order;
          alu_transaction0.instr = rn_is_in0.instr;
          alu_transaction0.rs1_addr = rn_is_in0.rs1;
          alu_transaction0.rs2_addr = rn_is_in0.rs2;
          alu_transaction0.pc = rn_is_in0.pc;
          alu_transaction0.pc_next = rn_is_in0.pc_next;
        end
        {axor, base_f7}: begin   //XOR

          alu_transaction0.valid           = 1'b1;
          alu_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          alu_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          alu_transaction0.paddr1          = rn_is_in0.paddr1;
          alu_transaction0.paddr2_exists   = 1'b1;
          alu_transaction0.paddr2          = rn_is_in0.paddr2;

          alu_transaction0.alu_operation = alu_xor;
          alu_transaction0.pdest         = rn_is_in0.pdest;
          alu_transaction0.rd_addr       = rn_is_in0.rd;
          alu_transaction0.is_alu_imm    = 1'b0;
          alu_transaction0.alu_t_imm     = '0;
          alu_transaction0.is_auipc      = 1'b0;
          alu_transaction0.is_lui        = 1'b0;
          alu_transaction0.rob_index     = rn_is_in0.rob_index;
          // alu_transaction1.pc            = '0;

          alu_transaction0.order = rn_is_in0.order;
          alu_transaction0.instr = rn_is_in0.instr;
          alu_transaction0.rs1_addr = rn_is_in0.rs1;
          alu_transaction0.rs2_addr = rn_is_in0.rs2;
          alu_transaction0.pc = rn_is_in0.pc;
          alu_transaction0.pc_next = rn_is_in0.pc_next;
        end
        {aor, base_f7}: begin   //OR

          alu_transaction0.valid           = 1'b1;
          alu_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          alu_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          alu_transaction0.paddr1          = rn_is_in0.paddr1;
          alu_transaction0.paddr2_exists   = 1'b1;
          alu_transaction0.paddr2          = rn_is_in0.paddr2;

          alu_transaction0.alu_operation = alu_or;
          alu_transaction0.pdest         = rn_is_in0.pdest;
          alu_transaction0.rd_addr       = rn_is_in0.rd;
          alu_transaction0.is_alu_imm    = 1'b0;
          alu_transaction0.alu_t_imm     = '0;
          alu_transaction0.is_auipc      = 1'b0;
          alu_transaction0.is_lui        = 1'b0;
          alu_transaction0.rob_index     = rn_is_in0.rob_index;
          // alu_transaction1.pc            = '0;

          alu_transaction0.order = rn_is_in0.order;
          alu_transaction0.instr = rn_is_in0.instr;
          alu_transaction0.rs1_addr = rn_is_in0.rs1;
          alu_transaction0.rs2_addr = rn_is_in0.rs2;
          alu_transaction0.pc = rn_is_in0.pc;
          alu_transaction0.pc_next = rn_is_in0.pc_next;
        end
        {aand, base_f7}: begin   //AND

          alu_transaction0.valid           = 1'b1;
          alu_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            alu_transaction0.rs1_ready = 1'b1;
          end
          alu_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            alu_transaction0.rs2_ready = 1'b1;
          end
          alu_transaction0.paddr1          = rn_is_in0.paddr1;
          alu_transaction0.paddr2_exists   = 1'b1;
          alu_transaction0.paddr2          = rn_is_in0.paddr2;

          alu_transaction0.alu_operation = alu_and;
          alu_transaction0.pdest         = rn_is_in0.pdest;
          alu_transaction0.rd_addr       = rn_is_in0.rd;
          alu_transaction0.is_alu_imm    = 1'b0;
          alu_transaction0.alu_t_imm     = '0;
          alu_transaction0.is_auipc      = 1'b0;
          alu_transaction0.is_lui        = 1'b0;
          alu_transaction0.rob_index     = rn_is_in0.rob_index;
          // alu_transaction1.pc            = '0;

          alu_transaction0.order = rn_is_in0.order;
          alu_transaction0.instr = rn_is_in0.instr;
          alu_transaction0.rs1_addr = rn_is_in0.rs1;
          alu_transaction0.rs2_addr = rn_is_in0.rs2;
          alu_transaction0.pc = rn_is_in0.pc;
          alu_transaction0.pc_next = rn_is_in0.pc_next;
        end
        {slt, base_f7}: begin   //SLT

          br_cmp_transaction0.valid           = 1'b1;
          br_cmp_transaction0.rs1_ready = rn_is_in0.paddr1_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
              br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
              br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
              br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
              br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
              br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
              br_cmp_transaction0.rs1_ready = 1'b1;
          end
          br_cmp_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          br_cmp_transaction0.paddr1          = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2_exists   = 1'b1;
          br_cmp_transaction0.paddr2          = rn_is_in0.paddr2;

          br_cmp_transaction0.is_branch        = 1'b0; //cmp
          br_cmp_transaction0.slt_type         = slt_oper;
          br_cmp_transaction0.cmp_operation    = blt;
          br_cmp_transaction0.paddr1           = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2           = rn_is_in0.paddr2;
          br_cmp_transaction0.br_cmp_imm[11:0] = '0;
          br_cmp_transaction0.pdest            = rn_is_in0.pdest;
          br_cmp_transaction0.rob_index        = rn_is_in0.rob_index;
          br_cmp_transaction0.rd_addr          = rn_is_in0.rd;

          br_cmp_transaction0.order = rn_is_in0.order;
          br_cmp_transaction0.instr = rn_is_in0.instr;
          br_cmp_transaction0.rs1_addr = rn_is_in0.rs1;
          br_cmp_transaction0.rs2_addr = rn_is_in0.rs2;
          br_cmp_transaction0.pc = rn_is_in0.pc;
          br_cmp_transaction0.pc_next = rn_is_in0.pc_next;
        end
        {sltu, base_f7}: begin   //SLTU

          br_cmp_transaction0.valid           = 1'b1;
          br_cmp_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          
          br_cmp_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          br_cmp_transaction0.paddr1          = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2_exists   = 1'b1;
          br_cmp_transaction0.paddr2          = rn_is_in0.paddr2;

          br_cmp_transaction0.is_branch        = 1'b0; //cmp
          br_cmp_transaction0.slt_type         = sltu_oper;
          br_cmp_transaction0.cmp_operation    = bltu;
          br_cmp_transaction0.paddr1           = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2           = rn_is_in0.paddr2;
          br_cmp_transaction0.br_cmp_imm[11:0] = '0;
          br_cmp_transaction0.pdest            = rn_is_in0.pdest;
          br_cmp_transaction0.rob_index        = rn_is_in0.rob_index;
          br_cmp_transaction0.rd_addr          = rn_is_in0.rd;

          br_cmp_transaction0.order = rn_is_in0.order;
          br_cmp_transaction0.instr = rn_is_in0.instr;
          br_cmp_transaction0.rs1_addr = rn_is_in0.rs1;
          br_cmp_transaction0.rs2_addr = rn_is_in0.rs2;
          br_cmp_transaction0.pc = rn_is_in0.pc;
          br_cmp_transaction0.pc_next = rn_is_in0.pc_next;
        end
        //MUL and DIV
        {mul, mul_div_f7}: begin   //MUL

          mul_transaction0.valid           = 1'b1;
          mul_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          mul_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          mul_transaction0.paddr1          = rn_is_in0.paddr1;
          mul_transaction0.paddr2_exists   = 1'b1;
          mul_transaction0.paddr2          = rn_is_in0.paddr2;

          mul_transaction0.mul_operation = sig_sig_lo;
          mul_transaction0.pdest         = rn_is_in0.pdest;
          mul_transaction0.rob_index     = rn_is_in0.rob_index;
          mul_transaction0.rd_addr       = rn_is_in0.rd;

          mul_transaction0.order = rn_is_in0.order;
          mul_transaction0.instr = rn_is_in0.instr;
          mul_transaction0.rs1_addr = rn_is_in0.rs1;
          mul_transaction0.rs2_addr = rn_is_in0.rs2;
          mul_transaction0.pc = rn_is_in0.pc;
          mul_transaction0.pc_next = rn_is_in0.pc_next;
        end
        {mulh, mul_div_f7}: begin   //MULH

          mul_transaction0.valid           = 1'b1;
          mul_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          mul_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          mul_transaction0.paddr1          = rn_is_in0.paddr1;
          mul_transaction0.paddr2_exists   = 1'b1;
          mul_transaction0.paddr2          = rn_is_in0.paddr2;

          mul_transaction0.mul_operation = sig_sig_hi;
          mul_transaction0.pdest         = rn_is_in0.pdest;
          mul_transaction0.rob_index     = rn_is_in0.rob_index;
          mul_transaction0.rd_addr       = rn_is_in0.rd;

          mul_transaction0.order = rn_is_in0.order;
          mul_transaction0.instr = rn_is_in0.instr;
          mul_transaction0.rs1_addr = rn_is_in0.rs1;
          mul_transaction0.rs2_addr = rn_is_in0.rs2;
          mul_transaction0.pc = rn_is_in0.pc;
          mul_transaction0.pc_next = rn_is_in0.pc_next;
        end
        {mulhsu, mul_div_f7}: begin   //MULHSU

          mul_transaction0.valid           = 1'b1;
          mul_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          mul_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          mul_transaction0.paddr1          = rn_is_in0.paddr1;
          mul_transaction0.paddr2_exists   = 1'b1;
          mul_transaction0.paddr2          = rn_is_in0.paddr2;

          mul_transaction0.mul_operation = sig_uns_hi;
          mul_transaction0.pdest         = rn_is_in0.pdest;
          mul_transaction0.rob_index     = rn_is_in0.rob_index;
          mul_transaction0.rd_addr       = rn_is_in0.rd;

          mul_transaction0.order = rn_is_in0.order;
          mul_transaction0.instr = rn_is_in0.instr;
          mul_transaction0.rs1_addr = rn_is_in0.rs1;
          mul_transaction0.rs2_addr = rn_is_in0.rs2;
          mul_transaction0.pc = rn_is_in0.pc;
          mul_transaction0.pc_next = rn_is_in0.pc_next;
        end
        {mulhu, mul_div_f7}: begin   //MULHU

          mul_transaction0.valid           = 1'b1;
          mul_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            mul_transaction0.rs1_ready = 1'b1;
          end
          mul_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            mul_transaction0.rs2_ready = 1'b1;
          end
          mul_transaction0.paddr1          = rn_is_in0.paddr1;
          mul_transaction0.paddr2_exists   = 1'b1;
          mul_transaction0.paddr2          = rn_is_in0.paddr2;

          mul_transaction0.mul_operation = uns_uns_hi;
          mul_transaction0.pdest         = rn_is_in0.pdest;
          mul_transaction0.rob_index     = rn_is_in0.rob_index;
          mul_transaction0.rd_addr       = rn_is_in0.rd;

          mul_transaction0.order = rn_is_in0.order;
          mul_transaction0.instr = rn_is_in0.instr;
          mul_transaction0.rs1_addr = rn_is_in0.rs1;
          mul_transaction0.rs2_addr = rn_is_in0.rs2;
          mul_transaction0.pc = rn_is_in0.pc;
          mul_transaction0.pc_next = rn_is_in0.pc_next;
        end
        {div, mul_div_f7}: begin   //DIV

          div_transaction0.valid           = 1'b1;
          div_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          div_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          div_transaction0.paddr1          = rn_is_in0.paddr1;
          div_transaction0.paddr2_exists   = 1'b1;
          div_transaction0.paddr2          = rn_is_in0.paddr2;

          div_transaction0.div_operation = sig_div;
          div_transaction0.pdest         = rn_is_in0.pdest;
          div_transaction0.rob_index     = rn_is_in0.rob_index;
          div_transaction0.rd_addr       = rn_is_in0.rd;

          div_transaction0.order = rn_is_in0.order;
          div_transaction0.instr = rn_is_in0.instr;
          div_transaction0.rs1_addr = rn_is_in0.rs1;
          div_transaction0.rs2_addr = rn_is_in0.rs2;
          div_transaction0.pc = rn_is_in0.pc;
          div_transaction0.pc_next = rn_is_in0.pc_next;
        end
        {divu, mul_div_f7}: begin   //DIVU

          div_transaction0.valid           = 1'b1;
          div_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          div_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          div_transaction0.paddr1          = rn_is_in0.paddr1;
          div_transaction0.paddr2_exists   = 1'b1;
          div_transaction0.paddr2          = rn_is_in0.paddr2;

          div_transaction0.div_operation = uns_div;
          div_transaction0.pdest         = rn_is_in0.pdest;
          div_transaction0.rob_index     = rn_is_in0.rob_index;
          div_transaction0.rd_addr       = rn_is_in0.rd;

          div_transaction0.order = rn_is_in0.order;
          div_transaction0.instr = rn_is_in0.instr;
          div_transaction0.rs1_addr = rn_is_in0.rs1;
          div_transaction0.rs2_addr = rn_is_in0.rs2;
          div_transaction0.pc = rn_is_in0.pc;
          div_transaction0.pc_next = rn_is_in0.pc_next;
        end
        {rem, mul_div_f7}: begin   //REM

          div_transaction0.valid           = 1'b1;
          div_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          div_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          div_transaction0.paddr1          = rn_is_in0.paddr1;
          div_transaction0.paddr2_exists   = 1'b1;
          div_transaction0.paddr2          = rn_is_in0.paddr2;

          div_transaction0.div_operation = sig_rem;
          div_transaction0.pdest         = rn_is_in0.pdest;
          div_transaction0.rob_index     = rn_is_in0.rob_index;
          div_transaction0.rd_addr       = rn_is_in0.rd;

          div_transaction0.order = rn_is_in0.order;
          div_transaction0.instr = rn_is_in0.instr;
          div_transaction0.rs1_addr = rn_is_in0.rs1;
          div_transaction0.rs2_addr = rn_is_in0.rs2;
          div_transaction0.pc = rn_is_in0.pc;
          div_transaction0.pc_next = rn_is_in0.pc_next;
        end
        {remu, mul_div_f7}: begin   //REMU

          div_transaction0.valid           = 1'b1;
          div_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            div_transaction0.rs1_ready = 1'b1;
          end
          div_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            div_transaction0.rs2_ready = 1'b1;
          end
          div_transaction0.paddr1          = rn_is_in0.paddr1;
          div_transaction0.paddr2_exists   = 1'b1;
          div_transaction0.paddr2          = rn_is_in0.paddr2;

          div_transaction0.div_operation = uns_rem;
          div_transaction0.pdest         = rn_is_in0.pdest;
          div_transaction0.rob_index     = rn_is_in0.rob_index;
          div_transaction0.rd_addr       = rn_is_in0.rd;

          div_transaction0.order = rn_is_in0.order;
          div_transaction0.instr = rn_is_in0.instr;
          div_transaction0.rs1_addr = rn_is_in0.rs1;
          div_transaction0.rs2_addr = rn_is_in0.rs2;
          div_transaction0.pc = rn_is_in0.pc;
          div_transaction0.pc_next = rn_is_in0.pc_next;
        end
        default: begin    //INVALID
          alu_transaction0.valid    = 1'b0;
          mul_transaction0.valid    = 1'b0;
          div_transaction0.valid    = 1'b0;
          br_cmp_transaction0.valid = 1'b0;
        end
      endcase
    end
    else if(store_operation0) begin
      mem_transaction0.valid            = 1'b1;
      mem_transaction0.mem_base_paddr1  = rn_is_in0.paddr1;

      mem_transaction0.rs1_ready        = rn_is_in0.paddr1_ready;
      if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            mem_transaction0.rs1_ready = 1'b1;
          end
      else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
        mem_transaction0.rs1_ready = 1'b1;
      end
      else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
        mem_transaction0.rs1_ready = 1'b1;
      end
      else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
        mem_transaction0.rs1_ready = 1'b1;
      end
      else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
        mem_transaction0.rs1_ready = 1'b1;
      end
      else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
        mem_transaction0.rs1_ready = 1'b1;
      end
      mem_transaction0.mem_src_paddr2   = rn_is_in0.paddr2;
      mem_transaction0.paddr2_exists    = 1'b1;

      mem_transaction0.rs2_ready        = rn_is_in0.paddr2_ready;
      if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
        mem_transaction0.rs2_ready = 1'b1;
      end
      else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
        mem_transaction0.rs2_ready = 1'b1;
      end
      else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
        mem_transaction0.rs2_ready = 1'b1;
      end
      else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
        mem_transaction0.rs2_ready = 1'b1;
      end
      else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
        mem_transaction0.rs2_ready = 1'b1;
      end
      else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
        mem_transaction0.rs2_ready = 1'b1;
      end

      mem_transaction0.pdest    = rn_is_in0.pdest;
      mem_transaction0.rd_addr  = rn_is_in0.rd;

      mem_transaction0.order    = rn_is_in0.order;
      mem_transaction0.instr    = rn_is_in0.instr;
      mem_transaction0.rs1_addr = rn_is_in0.rs1;
      mem_transaction0.rs2_addr = rn_is_in0.rs2;
      mem_transaction0.pc       = rn_is_in0.pc;
      mem_transaction0.pc_next  = rn_is_in0.pc_next;

      instruction_to_push0.word = rn_is_in0.instr;
      mem_transaction0.mem_rmask = '0;

      mem_transaction0.mem_funct3 = instruction_to_push0.s_type.funct3;
      mem_transaction0.mem_imm[11:5] = instruction_to_push0.s_type.imm_s_top;
      mem_transaction0.mem_imm[4:0]  = instruction_to_push0.s_type.imm_s_bot;

      mem_transaction0.rob_index = rn_is_in0.rob_index;

      mem_transaction0.is_store = 1'b1;
    end
    else if(load_operation0) begin
      mem_transaction0.valid            = 1'b1;
      mem_transaction0.mem_base_paddr1  = rn_is_in0.paddr1;

      mem_transaction0.rs1_ready        = rn_is_in0.paddr1_ready;
      if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            mem_transaction0.rs1_ready = 1'b1;
          end
      else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
        mem_transaction0.rs1_ready = 1'b1;
      end
      else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
        mem_transaction0.rs1_ready = 1'b1;
      end
      else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
        mem_transaction0.rs1_ready = 1'b1;
      end
      else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
        mem_transaction0.rs1_ready = 1'b1;
      end
      else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
        mem_transaction0.rs1_ready = 1'b1;
      end
      
      mem_transaction0.paddr2_exists    = 1'b0;

      mem_transaction0.pdest    = rn_is_in0.pdest;
      mem_transaction0.rd_addr  = rn_is_in0.rd;

      mem_transaction0.order    = rn_is_in0.order;
      mem_transaction0.instr    = rn_is_in0.instr;
      mem_transaction0.rs1_addr = rn_is_in0.rs1;
      mem_transaction0.rs2_addr = rn_is_in0.rs2;
      mem_transaction0.pc       = rn_is_in0.pc;
      mem_transaction0.pc_next  = rn_is_in0.pc_next;

      instruction_to_push0.word = rn_is_in0.instr;
      mem_transaction0.mem_wmask = '0;

      mem_transaction0.mem_funct3    = instruction_to_push0.i_type.funct3;
      mem_transaction0.mem_imm[11:0] = instruction_to_push0.i_type.i_imm;

      mem_transaction0.rob_index = rn_is_in0.rob_index;

      mem_transaction0.is_store = 1'b0;
    end
    else if(jal_operation0) begin
      br_cmp_transaction0.valid           = 1'b1;
      br_cmp_transaction0.rs1_ready       = 1'b1;
      br_cmp_transaction0.rs2_ready       = 1'b1;
      br_cmp_transaction0.paddr2_exists   = 1'b0;

      br_cmp_transaction0.is_branch        = 1'b0; //cmp
      br_cmp_transaction0.is_jal           = 1'b1;
      br_cmp_transaction0.jal_imm[20:0] = rn_is_in0.imm[20:0];
      br_cmp_transaction0.pdest            = rn_is_in0.pdest;
      br_cmp_transaction0.rob_index        = rn_is_in0.rob_index;
      br_cmp_transaction0.rd_addr          = rn_is_in0.rd;

      br_cmp_transaction0.order = rn_is_in0.order;
      br_cmp_transaction0.instr = rn_is_in0.instr;
      br_cmp_transaction0.pc = rn_is_in0.pc;
      br_cmp_transaction0.pc_next = rn_is_in0.pc_next;
    end
    else if(jalr_operation0) begin
      br_cmp_transaction0.branch_prediction = rn_is_in0.branch_prediction;

      br_cmp_transaction0.valid           = 1'b1;
      br_cmp_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
      if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
        br_cmp_transaction0.rs1_ready = 1'b1;
      end
      else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
        br_cmp_transaction0.rs1_ready = 1'b1;
      end
      else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
        br_cmp_transaction0.rs1_ready = 1'b1;
      end
      else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
        br_cmp_transaction0.rs1_ready = 1'b1;
      end
      else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
        br_cmp_transaction0.rs1_ready = 1'b1;
      end
      else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
        br_cmp_transaction0.rs1_ready = 1'b1;
      end
      br_cmp_transaction0.rs2_ready       = 1'b1;

      br_cmp_transaction0.paddr1          = rn_is_in0.paddr1;
      br_cmp_transaction0.paddr2_exists   = 1'b0;

      br_cmp_transaction0.is_branch        = 1'b0; //cmp
      br_cmp_transaction0.is_jalr          = 1'b1;
      br_cmp_transaction0.paddr1           = rn_is_in0.paddr1;
      br_cmp_transaction0.br_cmp_imm[11:0] = rn_is_in0.imm[11:0];
      br_cmp_transaction0.pdest            = rn_is_in0.pdest;
      br_cmp_transaction0.rob_index        = rn_is_in0.rob_index;
      br_cmp_transaction0.rd_addr          = rn_is_in0.rd;

      br_cmp_transaction0.order = rn_is_in0.order;
      br_cmp_transaction0.instr = rn_is_in0.instr;
      br_cmp_transaction0.rs1_addr = rn_is_in0.rs1;
      br_cmp_transaction0.pc = rn_is_in0.pc;
      br_cmp_transaction0.pc_next = rn_is_in0.pc_next;
    end
    else if(br_operation0) begin   // Branch operation
      br_cmp_transaction0.branch_prediction = rn_is_in0.branch_prediction;
      unique case(rn_is_in0.funct3)
        beq: begin
          br_cmp_transaction0.valid           = 1'b1;
          br_cmp_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          br_cmp_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          br_cmp_transaction0.paddr1          = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2_exists   = 1'b1;
          br_cmp_transaction0.paddr2          = rn_is_in0.paddr2;

          br_cmp_transaction0.is_branch        = 1'b1; //cmp
          br_cmp_transaction0.cmp_operation    = beq;
          br_cmp_transaction0.paddr1           = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2           = rn_is_in0.paddr2;
          br_cmp_transaction0.br_cmp_imm[11:0] = '0;
          br_cmp_transaction0.br_offset[31:0] = rn_is_in0.imm[31:0];
          br_cmp_transaction0.pdest            = rn_is_in0.pdest;
          br_cmp_transaction0.rob_index        = rn_is_in0.rob_index;
          br_cmp_transaction0.rd_addr          = rn_is_in0.rd;

          br_cmp_transaction0.order = rn_is_in0.order;
          br_cmp_transaction0.instr = rn_is_in0.instr;
          br_cmp_transaction0.rs1_addr = rn_is_in0.rs1;
          br_cmp_transaction0.rs2_addr = rn_is_in0.rs2;
          br_cmp_transaction0.pc = rn_is_in0.pc;
          br_cmp_transaction0.pc_next = rn_is_in0.pc_next;
        end
        bne: begin
          br_cmp_transaction0.valid           = 1'b1;
          br_cmp_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          br_cmp_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          br_cmp_transaction0.paddr1          = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2_exists   = 1'b1;
          br_cmp_transaction0.paddr2          = rn_is_in0.paddr2;

          br_cmp_transaction0.is_branch        = 1'b1; //cmp
          br_cmp_transaction0.cmp_operation    = bne;
          br_cmp_transaction0.paddr1           = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2           = rn_is_in0.paddr2;
          br_cmp_transaction0.br_cmp_imm[11:0] = '0;
          br_cmp_transaction0.br_offset[31:0] = rn_is_in0.imm[31:0];
          br_cmp_transaction0.pdest            = rn_is_in0.pdest;
          br_cmp_transaction0.rob_index        = rn_is_in0.rob_index;
          br_cmp_transaction0.rd_addr          = rn_is_in0.rd;

          br_cmp_transaction0.order = rn_is_in0.order;
          br_cmp_transaction0.instr = rn_is_in0.instr;
          br_cmp_transaction0.rs1_addr = rn_is_in0.rs1;
          br_cmp_transaction0.rs2_addr = rn_is_in0.rs2;
          br_cmp_transaction0.pc = rn_is_in0.pc;
          br_cmp_transaction0.pc_next = rn_is_in0.pc_next;
        end
        blt: begin
          br_cmp_transaction0.valid           = 1'b1;
          br_cmp_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          br_cmp_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          br_cmp_transaction0.paddr1          = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2_exists   = 1'b1;
          br_cmp_transaction0.paddr2          = rn_is_in0.paddr2;

          br_cmp_transaction0.is_branch        = 1'b1; //cmp
          br_cmp_transaction0.cmp_operation    = blt;
          br_cmp_transaction0.paddr1           = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2           = rn_is_in0.paddr2;
          br_cmp_transaction0.br_cmp_imm[11:0] = '0;
          br_cmp_transaction0.br_offset[31:0] = rn_is_in0.imm[31:0];
          br_cmp_transaction0.pdest            = rn_is_in0.pdest;
          br_cmp_transaction0.rob_index        = rn_is_in0.rob_index;
          br_cmp_transaction0.rd_addr          = rn_is_in0.rd;

          br_cmp_transaction0.order = rn_is_in0.order;
          br_cmp_transaction0.instr = rn_is_in0.instr;
          br_cmp_transaction0.rs1_addr = rn_is_in0.rs1;
          br_cmp_transaction0.rs2_addr = rn_is_in0.rs2;
          br_cmp_transaction0.pc = rn_is_in0.pc;
          br_cmp_transaction0.pc_next = rn_is_in0.pc_next;
        end
        bge: begin
          br_cmp_transaction0.valid           = 1'b1;
          br_cmp_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          br_cmp_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          br_cmp_transaction0.paddr1          = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2_exists   = 1'b1;
          br_cmp_transaction0.paddr2          = rn_is_in0.paddr2;

          br_cmp_transaction0.is_branch        = 1'b1; //cmp
          br_cmp_transaction0.cmp_operation    = bge;
          br_cmp_transaction0.paddr1           = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2           = rn_is_in0.paddr2;
          br_cmp_transaction0.br_cmp_imm[11:0] = '0;
          br_cmp_transaction0.br_offset[31:0] = rn_is_in0.imm[31:0];
          br_cmp_transaction0.pdest            = rn_is_in0.pdest;
          br_cmp_transaction0.rob_index        = rn_is_in0.rob_index;
          br_cmp_transaction0.rd_addr          = rn_is_in0.rd;

          br_cmp_transaction0.order = rn_is_in0.order;
          br_cmp_transaction0.instr = rn_is_in0.instr;
          br_cmp_transaction0.rs1_addr = rn_is_in0.rs1;
          br_cmp_transaction0.rs2_addr = rn_is_in0.rs2;
          br_cmp_transaction0.pc = rn_is_in0.pc;
          br_cmp_transaction0.pc_next = rn_is_in0.pc_next;
        end
        bltu: begin
          br_cmp_transaction0.valid           = 1'b1;
          br_cmp_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          br_cmp_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          br_cmp_transaction0.paddr1          = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2_exists   = 1'b1;
          br_cmp_transaction0.paddr2          = rn_is_in0.paddr2;

          br_cmp_transaction0.is_branch        = 1'b1; //cmp
          br_cmp_transaction0.cmp_operation    = bltu;
          br_cmp_transaction0.paddr1           = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2           = rn_is_in0.paddr2;
          br_cmp_transaction0.br_cmp_imm[11:0] = '0;
          br_cmp_transaction0.br_offset[31:0] = rn_is_in0.imm[31:0];
          br_cmp_transaction0.pdest            = rn_is_in0.pdest;
          br_cmp_transaction0.rob_index        = rn_is_in0.rob_index;
          br_cmp_transaction0.rd_addr          = rn_is_in0.rd;

          br_cmp_transaction0.order = rn_is_in0.order;
          br_cmp_transaction0.instr = rn_is_in0.instr;
          br_cmp_transaction0.rs1_addr = rn_is_in0.rs1;
          br_cmp_transaction0.rs2_addr = rn_is_in0.rs2;
          br_cmp_transaction0.pc = rn_is_in0.pc;
          br_cmp_transaction0.pc_next = rn_is_in0.pc_next;
        end
        bgeu: begin
          br_cmp_transaction0.valid           = 1'b1;
          br_cmp_transaction0.rs1_ready       = rn_is_in0.paddr1_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr1) begin
            br_cmp_transaction0.rs1_ready = 1'b1;
          end
          br_cmp_transaction0.rs2_ready       = rn_is_in0.paddr2_ready;
          if (wb_rn_status0 && wb_rn_paddr0 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status1 && wb_rn_paddr1 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status2 && wb_rn_paddr2 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status3 && wb_rn_paddr3 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status4 && wb_rn_paddr4 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          else if (wb_rn_status5 && wb_rn_paddr5 == rn_is_in0.paddr2) begin
            br_cmp_transaction0.rs2_ready = 1'b1;
          end
          br_cmp_transaction0.paddr1          = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2_exists   = 1'b1;
          br_cmp_transaction0.paddr2          = rn_is_in0.paddr2;

          br_cmp_transaction0.is_branch        = 1'b1; //cmp
          br_cmp_transaction0.cmp_operation    = bgeu;
          br_cmp_transaction0.paddr1           = rn_is_in0.paddr1;
          br_cmp_transaction0.paddr2           = rn_is_in0.paddr2;
          br_cmp_transaction0.br_cmp_imm[11:0] = '0;
          br_cmp_transaction0.br_offset[31:0] = rn_is_in0.imm[31:0];
          br_cmp_transaction0.pdest            = rn_is_in0.pdest;
          br_cmp_transaction0.rob_index        = rn_is_in0.rob_index;
          br_cmp_transaction0.rd_addr          = rn_is_in0.rd;

          br_cmp_transaction0.order = rn_is_in0.order;
          br_cmp_transaction0.instr = rn_is_in0.instr;
          br_cmp_transaction0.rs1_addr = rn_is_in0.rs1;
          br_cmp_transaction0.rs2_addr = rn_is_in0.rs2;
          br_cmp_transaction0.pc = rn_is_in0.pc;
          br_cmp_transaction0.pc_next = rn_is_in0.pc_next;
        end
        default: begin
          br_cmp_transaction0 = '0;
        end
      endcase
    end
    
    //br1_rsqueue_we1     = '0;

    alu1_rsqueue_we1    = '0;
    mul1_rsqueue_we1    = '0;
    div1_rsqueue_we1    = '0;
    br1_rsqueue_we1     = '0;
    br1_rsqueue_wdata1  = '0;
    mem1_rsqueue_we1    = '0;

    alu_transaction1    = '0;
    mul_transaction1    = '0;
    div_transaction1    = '0;
    br_cmp_transaction1 = '0;
    mem_transaction1    = '0;

    instruction_to_push1 = '0;


    if(lui_operation1) begin   //LUI

      alu_transaction1.valid           = 1'b1;
      alu_transaction1.rs1_ready       = 1'b1;
      alu_transaction1.rs2_ready       = 1'b1;
      alu_transaction1.paddr1          = '0;
      alu_transaction1.paddr2_exists   = 1'b0;
      alu_transaction1.paddr2          = '0;
      
      alu_transaction1.alu_operation   = '0;
      alu_transaction1.pdest           = rn_is_in1.pdest;
      alu_transaction1.rd_addr         = rn_is_in1.rd;
      alu_transaction1.is_alu_imm      = 1'b0;
      alu_transaction1.alu_t_imm       = rn_is_in1.imm[31:12];
      alu_transaction1.is_auipc        = 1'b0;
      alu_transaction1.is_lui          = 1'b1;
      alu_transaction1.rob_index       = rn_is_in1.rob_index;
      // alu_transaction1.pc              = '0;

      alu_transaction1.order = rn_is_in1.order;
      alu_transaction1.instr = rn_is_in1.instr;
      alu_transaction1.rs1_addr = rn_is_in1.rs1;
      alu_transaction1.rs2_addr = rn_is_in1.rs2;
      alu_transaction1.pc = rn_is_in1.pc;
      alu_transaction1.pc_next = rn_is_in1.pc_next;
    end
    else if(auipc_operation1) begin  //AUIPC

      alu_transaction1.valid           = 1'b1;
      alu_transaction1.rs1_ready       = 1'b1;
      alu_transaction1.rs2_ready       = 1'b1;
      alu_transaction1.paddr1          = '0;
      alu_transaction1.paddr2_exists   = 1'b0;
      alu_transaction1.paddr2          = '0;

      alu_transaction1.alu_operation   = '0;
      alu_transaction1.pdest           = rn_is_in1.pdest;
      alu_transaction1.rd_addr         = rn_is_in1.rd;
      alu_transaction1.is_alu_imm      = 1'b0;
      alu_transaction1.alu_t_imm       = rn_is_in1.imm[31:12];
      alu_transaction1.is_auipc        = 1'b1;
      alu_transaction1.is_lui          = 1'b0;
      alu_transaction1.rob_index       = rn_is_in1.rob_index;
      alu_transaction1.pc              = rn_is_in1.pc;

      alu_transaction1.order = rn_is_in1.order;
      alu_transaction1.instr = rn_is_in1.instr;
      alu_transaction1.rs1_addr = rn_is_in1.rs1;
      alu_transaction1.rs2_addr = rn_is_in1.rs2;
      alu_transaction1.pc = rn_is_in1.pc;
      alu_transaction1.pc_next = rn_is_in1.pc_next;
    end
    else if(imm_operation1) begin
      unique case(rn_is_in1.funct3)
        add: begin   //ADDI
          alu_transaction1.valid           = 1'b1;
          alu_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          alu_transaction1.rs2_ready       = 1'b1;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          alu_transaction1.paddr1          = rn_is_in1.paddr1;
          alu_transaction1.paddr2_exists   = 1'b0;
          alu_transaction1.paddr2          = '0;

          alu_transaction1.alu_operation   = alu_add;
          alu_transaction1.pdest           = rn_is_in1.pdest;
          alu_transaction1.rd_addr         = rn_is_in1.rd;
          alu_transaction1.is_alu_imm      = 1'b1;
          alu_transaction1.alu_t_imm[11:0] = rn_is_in1.imm[11:0];
          alu_transaction1.is_auipc        = 1'b0;
          alu_transaction1.is_lui          = 1'b0;
          alu_transaction1.rob_index       = rn_is_in1.rob_index;
          // alu_transaction1.pc              = '0;

          alu_transaction1.order = rn_is_in1.order;
          alu_transaction1.instr = rn_is_in1.instr;
          alu_transaction1.rs1_addr = rn_is_in1.rs1;
          alu_transaction1.rs2_addr = rn_is_in1.rs2;
          alu_transaction1.pc = rn_is_in1.pc;
          alu_transaction1.pc_next = rn_is_in1.pc_next;
        end
        sll: begin   //SLLI

          alu_transaction1.valid           = 1'b1;
          alu_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          alu_transaction1.rs2_ready       = 1'b1;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          alu_transaction1.paddr1          = rn_is_in1.paddr1;
          alu_transaction1.paddr2_exists   = 1'b0;
          alu_transaction1.paddr2          = '0;

          alu_transaction1.alu_operation   = alu_sll;
          alu_transaction1.pdest           = rn_is_in1.pdest;
          alu_transaction1.rd_addr         = rn_is_in1.rd;
          alu_transaction1.is_alu_imm      = 1'b1;
          alu_transaction1.alu_t_imm[11:0] = rn_is_in1.imm[11:0];
          alu_transaction1.is_auipc        = 1'b0;
          alu_transaction1.is_lui          = 1'b0;
          alu_transaction1.rob_index       = rn_is_in1.rob_index;
          // alu_transaction1.pc              = '0;

          alu_transaction1.order = rn_is_in1.order;
          alu_transaction1.instr = rn_is_in1.instr;
          alu_transaction1.rs1_addr = rn_is_in1.rs1;
          alu_transaction1.rs2_addr = rn_is_in1.rs2;
          alu_transaction1.pc = rn_is_in1.pc;
          alu_transaction1.pc_next = rn_is_in1.pc_next;
        end
        sr: begin   //SRLI,//SRAI

          alu_transaction1.valid           = 1'b1;
          alu_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          alu_transaction1.rs2_ready       = 1'b1;
          alu_transaction1.paddr1          = rn_is_in1.paddr1;
          alu_transaction1.paddr2_exists   = 1'b0;
          alu_transaction1.paddr2          = '0;
          
          alu_transaction1.pdest           = rn_is_in1.pdest;
          alu_transaction1.rd_addr         = rn_is_in1.rd;
          alu_transaction1.is_alu_imm      = 1'b1;
          alu_transaction1.alu_t_imm[4:0] = rn_is_in1.imm[4:0];
          alu_transaction1.is_auipc        = 1'b0;
          alu_transaction1.is_lui          = 1'b0;
          alu_transaction1.rob_index       = rn_is_in1.rob_index;
          // alu_transaction1.pc              = '0;

          if(rn_is_in1.funct7 == sub_sra_f7) //SRAI
            alu_transaction1.alu_operation   = alu_sra;
          else                              //SRLI
            alu_transaction1.alu_operation   = alu_srl;

          alu_transaction1.order = rn_is_in1.order;
          alu_transaction1.instr = rn_is_in1.instr;
          alu_transaction1.rs1_addr = rn_is_in1.rs1;
          alu_transaction1.rs2_addr = rn_is_in1.rs2;
          alu_transaction1.pc = rn_is_in1.pc;
          alu_transaction1.pc_next = rn_is_in1.pc_next;     
        end
        axor: begin   //XORI
          alu_transaction1.valid           = 1'b1;
          alu_transaction1.alu_operation   = alu_xor;
          alu_transaction1.paddr1          = rn_is_in1.paddr1;
          alu_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          alu_transaction1.paddr2          = '0;
          alu_transaction1.pdest           = rn_is_in1.pdest;
          alu_transaction1.rd_addr         = rn_is_in1.rd;
          alu_transaction1.is_alu_imm      = 1'b1;
          alu_transaction1.alu_t_imm[11:0] = rn_is_in1.imm[11:0];
          alu_transaction1.is_auipc        = 1'b0;
          alu_transaction1.is_lui          = 1'b0;
          alu_transaction1.rob_index       = rn_is_in1.rob_index;
          // alu_transaction1.pc              = '0;

          alu_transaction1.order = rn_is_in1.order;
          alu_transaction1.instr = rn_is_in1.instr;
          alu_transaction1.rs1_addr = rn_is_in1.rs1;
          alu_transaction1.rs2_addr = rn_is_in1.rs2;
          alu_transaction1.pc = rn_is_in1.pc;
          alu_transaction1.pc_next = rn_is_in1.pc_next;
        end
        aor: begin   //ORI

          alu_transaction1.valid           = 1'b1;
          alu_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          alu_transaction1.rs2_ready       = 1'b1;
          alu_transaction1.paddr1          = rn_is_in1.paddr1;
          alu_transaction1.paddr2_exists   = 1'b0;
          alu_transaction1.paddr2          = '0;

          alu_transaction1.alu_operation   = alu_or;
          alu_transaction1.pdest           = rn_is_in1.pdest;
          alu_transaction1.rd_addr         = rn_is_in1.rd;
          alu_transaction1.is_alu_imm      = 1'b1;
          alu_transaction1.alu_t_imm[11:0] = rn_is_in1.imm[11:0];
          alu_transaction1.is_auipc        = 1'b0;
          alu_transaction1.is_lui          = 1'b0;
          alu_transaction1.rob_index       = rn_is_in1.rob_index;
          // alu_transaction1.pc              = '0;

          alu_transaction1.order = rn_is_in1.order;
          alu_transaction1.instr = rn_is_in1.instr;
          alu_transaction1.rs1_addr = rn_is_in1.rs1;
          alu_transaction1.rs2_addr = rn_is_in1.rs2;
          alu_transaction1.pc = rn_is_in1.pc;
          alu_transaction1.pc_next = rn_is_in1.pc_next;
        end
        aand: begin   //ANDI

          alu_transaction1.valid           = 1'b1;
          alu_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          alu_transaction1.rs2_ready       = 1'b1;
          alu_transaction1.paddr1          = rn_is_in1.paddr1;
          alu_transaction1.paddr2_exists   = 1'b0;
          alu_transaction1.paddr2          = '0;

          alu_transaction1.alu_operation   = alu_and;
          alu_transaction1.pdest           = rn_is_in1.pdest;
          alu_transaction1.rd_addr         = rn_is_in1.rd;
          alu_transaction1.is_alu_imm      = 1'b1;
          alu_transaction1.alu_t_imm[11:0] = rn_is_in1.imm[11:0];
          alu_transaction1.is_auipc        = 1'b0;
          alu_transaction1.is_lui          = 1'b0;
          alu_transaction1.rob_index       = rn_is_in1.rob_index;
          // alu_transaction1.pc              = '0;

          alu_transaction1.order = rn_is_in1.order;
          alu_transaction1.instr = rn_is_in1.instr;
          alu_transaction1.rs1_addr = rn_is_in1.rs1;
          alu_transaction1.rs2_addr = rn_is_in1.rs2;
          alu_transaction1.pc = rn_is_in1.pc;
          alu_transaction1.pc_next = rn_is_in1.pc_next;
        end
        slt: begin   //SLTI

          br_cmp_transaction1.valid            = 1'b1;
          br_cmp_transaction1.rs1_ready        = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          br_cmp_transaction1.rs2_ready        = 1'b1;
          br_cmp_transaction1.paddr1           = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2_exists    = 1'b0;
          br_cmp_transaction1.paddr2           = '0;

          br_cmp_transaction1.is_branch        = 1'b0; //cmp
          br_cmp_transaction1.slt_type         = slti_oper;
          br_cmp_transaction1.cmp_operation    = blt;
          br_cmp_transaction1.paddr1           = rn_is_in1.paddr1;

          br_cmp_transaction1.paddr2           = '0;
          br_cmp_transaction1.br_cmp_imm[11:0] = rn_is_in1.imm[11:0];
          br_cmp_transaction1.pdest            = rn_is_in1.pdest;
          br_cmp_transaction1.rd_addr          = rn_is_in1.rd;
          br_cmp_transaction1.rob_index        = rn_is_in1.rob_index;

          br_cmp_transaction1.order = rn_is_in1.order;
          br_cmp_transaction1.instr = rn_is_in1.instr;
          br_cmp_transaction1.rs1_addr = rn_is_in1.rs1;
          br_cmp_transaction1.rs2_addr = rn_is_in1.rs2;
          br_cmp_transaction1.pc = rn_is_in1.pc;
          br_cmp_transaction1.pc_next = rn_is_in1.pc_next;
        end
        sltu: begin   //SLTIU

          br_cmp_transaction1.valid            = 1'b1;
          br_cmp_transaction1.rs1_ready        = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          br_cmp_transaction1.rs2_ready        = 1'b1;
          br_cmp_transaction1.paddr1           = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2_exists    = 1'b0;
          br_cmp_transaction1.paddr2           = '0;

          br_cmp_transaction1.is_branch        = 1'b0; //cmp
          br_cmp_transaction1.slt_type         = sltiu_oper;
          br_cmp_transaction1.cmp_operation    = bltu;
          br_cmp_transaction1.paddr1           = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2           = '0;
          br_cmp_transaction1.br_cmp_imm[11:0] = rn_is_in1.imm[11:0];
          br_cmp_transaction1.pdest            = rn_is_in1.pdest;
          br_cmp_transaction1.rd_addr             = rn_is_in1.rd;
          br_cmp_transaction1.rob_index       = rn_is_in1.rob_index;

          br_cmp_transaction1.order = rn_is_in1.order;
          br_cmp_transaction1.instr = rn_is_in1.instr;
          br_cmp_transaction1.rs1_addr = rn_is_in1.rs1;
          br_cmp_transaction1.rs2_addr = rn_is_in1.rs2;
          br_cmp_transaction1.pc = rn_is_in1.pc;
          br_cmp_transaction1.pc_next = rn_is_in1.pc_next;
        end
        default: begin   //INVALID
          alu_transaction1.valid    = 1'b0;
          mul_transaction1.valid    = 1'b0;
          div_transaction1.valid    = 1'b0;
          br_cmp_transaction1.valid = 1'b0;
        end
      endcase
    end
    else if(reg_operation1) begin
      unique case({rn_is_in1.funct3, rn_is_in1.funct7})
        {add, base_f7}: begin   //ADD

          alu_transaction1.valid           = 1'b1;
          alu_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          alu_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          alu_transaction1.paddr1          = rn_is_in1.paddr1;
          alu_transaction1.paddr2_exists   = 1'b1;
          alu_transaction1.paddr2          = rn_is_in1.paddr2;

          alu_transaction1.alu_operation = alu_add;
          alu_transaction1.pdest         = rn_is_in1.pdest;
          alu_transaction1.rd_addr       = rn_is_in1.rd;
          alu_transaction1.is_alu_imm    = 1'b0;
          alu_transaction1.alu_t_imm     = '0;
          alu_transaction1.is_auipc      = 1'b0;
          alu_transaction1.is_lui        = 1'b0;
          alu_transaction1.rob_index     = rn_is_in1.rob_index;
          // alu_transaction1.pc            = '0;

          alu_transaction1.order = rn_is_in1.order;
          alu_transaction1.instr = rn_is_in1.instr;
          alu_transaction1.rs1_addr = rn_is_in1.rs1;
          alu_transaction1.rs2_addr = rn_is_in1.rs2;
          alu_transaction1.pc = rn_is_in1.pc;
          alu_transaction1.pc_next = rn_is_in1.pc_next;
        end
        {add, sub_sra_f7}: begin   //SUB

          alu_transaction1.valid           = 1'b1;
          alu_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          alu_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          alu_transaction1.paddr1          = rn_is_in1.paddr1;
          alu_transaction1.paddr2_exists   = 1'b1;
          alu_transaction1.paddr2          = rn_is_in1.paddr2;
          
          alu_transaction1.alu_operation = alu_sub;
          alu_transaction1.pdest         = rn_is_in1.pdest;
          alu_transaction1.rd_addr       = rn_is_in1.rd;
          alu_transaction1.is_alu_imm    = 1'b0;
          alu_transaction1.alu_t_imm     = '0;
          alu_transaction1.is_auipc      = 1'b0;
          alu_transaction1.is_lui        = 1'b0;
          alu_transaction1.rob_index     = rn_is_in1.rob_index;
          // alu_transaction1.pc            = '0;

          alu_transaction1.order = rn_is_in1.order;
          alu_transaction1.instr = rn_is_in1.instr;
          alu_transaction1.rs1_addr = rn_is_in1.rs1;
          alu_transaction1.rs2_addr = rn_is_in1.rs2;
          alu_transaction1.pc = rn_is_in1.pc;
          alu_transaction1.pc_next = rn_is_in1.pc_next;
        end
        {sll, base_f7}: begin   //SLL

          alu_transaction1.valid           = 1'b1;
          alu_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          alu_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          alu_transaction1.paddr1          = rn_is_in1.paddr1;
          alu_transaction1.paddr2_exists   = 1'b1;
          alu_transaction1.paddr2          = rn_is_in1.paddr2;

          alu_transaction1.alu_operation = alu_sll;
          alu_transaction1.pdest         = rn_is_in1.pdest;
          alu_transaction1.rd_addr       = rn_is_in1.rd;
          alu_transaction1.is_alu_imm    = 1'b0;
          alu_transaction1.alu_t_imm     = '0;
          alu_transaction1.is_auipc      = 1'b0;
          alu_transaction1.is_lui        = 1'b0;
          alu_transaction1.rob_index     = rn_is_in1.rob_index;
          // alu_transaction1.pc            = '0;

          alu_transaction1.order = rn_is_in1.order;
          alu_transaction1.instr = rn_is_in1.instr;
          alu_transaction1.rs1_addr = rn_is_in1.rs1;
          alu_transaction1.rs2_addr = rn_is_in1.rs2;
          alu_transaction1.pc = rn_is_in1.pc;
          alu_transaction1.pc_next = rn_is_in1.pc_next;
        end
        {sr, base_f7}: begin   //SRL

          alu_transaction1.valid           = 1'b1;
          alu_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          alu_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          alu_transaction1.paddr1          = rn_is_in1.paddr1;
          alu_transaction1.paddr2_exists   = 1'b1;
          alu_transaction1.paddr2          = rn_is_in1.paddr2;

          alu_transaction1.alu_operation = alu_srl;
          alu_transaction1.pdest         = rn_is_in1.pdest;
          alu_transaction1.rd_addr       = rn_is_in1.rd;
          alu_transaction1.is_alu_imm    = 1'b0;
          alu_transaction1.alu_t_imm     = '0;
          alu_transaction1.is_auipc      = 1'b0;
          alu_transaction1.is_lui        = 1'b0;
          alu_transaction1.rob_index     = rn_is_in1.rob_index;
          // alu_transaction1.pc            = '0;

          alu_transaction1.order = rn_is_in1.order;
          alu_transaction1.instr = rn_is_in1.instr;
          alu_transaction1.rs1_addr = rn_is_in1.rs1;
          alu_transaction1.rs2_addr = rn_is_in1.rs2;
          alu_transaction1.pc = rn_is_in1.pc;
         alu_transaction1.pc_next = rn_is_in1.pc_next;
        end
        {sr, sub_sra_f7}: begin   //SRA

          alu_transaction1.valid           = 1'b1;
          alu_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          alu_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          alu_transaction1.paddr1          = rn_is_in1.paddr1;
          alu_transaction1.paddr2_exists   = 1'b1;
          alu_transaction1.paddr2          = rn_is_in1.paddr2;

          alu_transaction1.alu_operation = alu_sra;
          alu_transaction1.pdest         = rn_is_in1.pdest;
          alu_transaction1.rd_addr       = rn_is_in1.rd;
          alu_transaction1.is_alu_imm    = 1'b0;
          alu_transaction1.alu_t_imm     = '0;
          alu_transaction1.is_auipc      = 1'b0;
          alu_transaction1.is_lui        = 1'b0;
          alu_transaction1.rob_index     = rn_is_in1.rob_index;
          // alu_transaction1.pc            = '0;

          alu_transaction1.order = rn_is_in1.order;
          alu_transaction1.instr = rn_is_in1.instr;
          alu_transaction1.rs1_addr = rn_is_in1.rs1;
          alu_transaction1.rs2_addr = rn_is_in1.rs2;
          alu_transaction1.pc = rn_is_in1.pc;
          alu_transaction1.pc_next = rn_is_in1.pc_next;
        end
        {axor, base_f7}: begin   //XOR

          alu_transaction1.valid           = 1'b1;
          alu_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          alu_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          alu_transaction1.paddr1          = rn_is_in1.paddr1;
          alu_transaction1.paddr2_exists   = 1'b1;
          alu_transaction1.paddr2          = rn_is_in1.paddr2;

          alu_transaction1.alu_operation = alu_xor;
          alu_transaction1.pdest         = rn_is_in1.pdest;
          alu_transaction1.rd_addr       = rn_is_in1.rd;
          alu_transaction1.is_alu_imm    = 1'b0;
          alu_transaction1.alu_t_imm     = '0;
          alu_transaction1.is_auipc      = 1'b0;
          alu_transaction1.is_lui        = 1'b0;
          alu_transaction1.rob_index     = rn_is_in1.rob_index;
          // alu_transaction1.pc            = '0;

          alu_transaction1.order = rn_is_in1.order;
          alu_transaction1.instr = rn_is_in1.instr;
          alu_transaction1.rs1_addr = rn_is_in1.rs1;
          alu_transaction1.rs2_addr = rn_is_in1.rs2;
          alu_transaction1.pc = rn_is_in1.pc;
          alu_transaction1.pc_next = rn_is_in1.pc_next;
        end
        {aor, base_f7}: begin   //OR

          alu_transaction1.valid           = 1'b1;
          alu_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          alu_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          alu_transaction1.paddr1          = rn_is_in1.paddr1;
          alu_transaction1.paddr2_exists   = 1'b1;
          alu_transaction1.paddr2          = rn_is_in1.paddr2;

          alu_transaction1.alu_operation = alu_or;
          alu_transaction1.pdest         = rn_is_in1.pdest;
          alu_transaction1.rd_addr       = rn_is_in1.rd;
          alu_transaction1.is_alu_imm    = 1'b0;
          alu_transaction1.alu_t_imm     = '0;
          alu_transaction1.is_auipc      = 1'b0;
          alu_transaction1.is_lui        = 1'b0;
          alu_transaction1.rob_index     = rn_is_in1.rob_index;
          // alu_transaction1.pc            = '0;

          alu_transaction1.order = rn_is_in1.order;
          alu_transaction1.instr = rn_is_in1.instr;
          alu_transaction1.rs1_addr = rn_is_in1.rs1;
          alu_transaction1.rs2_addr = rn_is_in1.rs2;
          alu_transaction1.pc = rn_is_in1.pc;
          alu_transaction1.pc_next = rn_is_in1.pc_next;
        end
        {aand, base_f7}: begin   //AND

          alu_transaction1.valid           = 1'b1;
          alu_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            alu_transaction1.rs1_ready = 1'b1;
          end
          alu_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            alu_transaction1.rs2_ready = 1'b1;
          end
          alu_transaction1.paddr1          = rn_is_in1.paddr1;
          alu_transaction1.paddr2_exists   = 1'b1;
          alu_transaction1.paddr2          = rn_is_in1.paddr2;

          alu_transaction1.alu_operation = alu_and;
          alu_transaction1.pdest         = rn_is_in1.pdest;
          alu_transaction1.rd_addr       = rn_is_in1.rd;
          alu_transaction1.is_alu_imm    = 1'b0;
          alu_transaction1.alu_t_imm     = '0;
          alu_transaction1.is_auipc      = 1'b0;
          alu_transaction1.is_lui        = 1'b0;
          alu_transaction1.rob_index     = rn_is_in1.rob_index;
          // alu_transaction1.pc            = '0;

          alu_transaction1.order = rn_is_in1.order;
          alu_transaction1.instr = rn_is_in1.instr;
          alu_transaction1.rs1_addr = rn_is_in1.rs1;
          alu_transaction1.rs2_addr = rn_is_in1.rs2;
          alu_transaction1.pc = rn_is_in1.pc;
          alu_transaction1.pc_next = rn_is_in1.pc_next;
        end
        {slt, base_f7}: begin   //SLT

          br_cmp_transaction1.valid           = 1'b1;
          br_cmp_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          br_cmp_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          br_cmp_transaction1.paddr1          = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2_exists   = 1'b1;
          br_cmp_transaction1.paddr2          = rn_is_in1.paddr2;

          br_cmp_transaction1.is_branch        = 1'b0; //cmp
          br_cmp_transaction1.slt_type         = slt_oper;
          br_cmp_transaction1.cmp_operation    = blt;
          br_cmp_transaction1.paddr1           = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2           = rn_is_in1.paddr2;
          br_cmp_transaction1.br_cmp_imm[11:0] = '0;
          br_cmp_transaction1.pdest            = rn_is_in1.pdest;
          br_cmp_transaction1.rob_index        = rn_is_in1.rob_index;
          br_cmp_transaction1.rd_addr          = rn_is_in1.rd;

          br_cmp_transaction1.order = rn_is_in1.order;
          br_cmp_transaction1.instr = rn_is_in1.instr;
          br_cmp_transaction1.rs1_addr = rn_is_in1.rs1;
          br_cmp_transaction1.rs2_addr = rn_is_in1.rs2;
          br_cmp_transaction1.pc = rn_is_in1.pc;
          br_cmp_transaction1.pc_next = rn_is_in1.pc_next;
        end
        {sltu, base_f7}: begin   //SLTU

          br_cmp_transaction1.valid           = 1'b1;
          br_cmp_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          br_cmp_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          br_cmp_transaction1.paddr1          = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2_exists   = 1'b1;
          br_cmp_transaction1.paddr2          = rn_is_in1.paddr2;

          br_cmp_transaction1.is_branch        = 1'b0; //cmp
          br_cmp_transaction1.slt_type         = sltu_oper;
          br_cmp_transaction1.cmp_operation    = bltu;
          br_cmp_transaction1.paddr1           = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2           = rn_is_in1.paddr2;
          br_cmp_transaction1.br_cmp_imm[11:0] = '0;
          br_cmp_transaction1.pdest            = rn_is_in1.pdest;
          br_cmp_transaction1.rob_index        = rn_is_in1.rob_index;
          br_cmp_transaction1.rd_addr          = rn_is_in1.rd;

          br_cmp_transaction1.order = rn_is_in1.order;
          br_cmp_transaction1.instr = rn_is_in1.instr;
          br_cmp_transaction1.rs1_addr = rn_is_in1.rs1;
          br_cmp_transaction1.rs2_addr = rn_is_in1.rs2;
          br_cmp_transaction1.pc = rn_is_in1.pc;
          br_cmp_transaction1.pc_next = rn_is_in1.pc_next;
        end
        //MUL and DIV
        {mul, mul_div_f7}: begin   //MUL

          mul_transaction1.valid           = 1'b1;
          mul_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          mul_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          mul_transaction1.paddr1          = rn_is_in1.paddr1;
          mul_transaction1.paddr2_exists   = 1'b1;
          mul_transaction1.paddr2          = rn_is_in1.paddr2;

          mul_transaction1.mul_operation = sig_sig_lo;
          mul_transaction1.pdest         = rn_is_in1.pdest;
          mul_transaction1.rob_index     = rn_is_in1.rob_index;
          mul_transaction1.rd_addr       = rn_is_in1.rd;

          mul_transaction1.order = rn_is_in1.order;
          mul_transaction1.instr = rn_is_in1.instr;
          mul_transaction1.rs1_addr = rn_is_in1.rs1;
          mul_transaction1.rs2_addr = rn_is_in1.rs2;
          mul_transaction1.pc = rn_is_in1.pc;
          mul_transaction1.pc_next = rn_is_in1.pc_next;
        end
        {mulh, mul_div_f7}: begin   //MULH

          mul_transaction1.valid           = 1'b1;
          mul_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          mul_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          mul_transaction1.paddr1          = rn_is_in1.paddr1;
          mul_transaction1.paddr2_exists   = 1'b1;
          mul_transaction1.paddr2          = rn_is_in1.paddr2;

          mul_transaction1.mul_operation = sig_sig_hi;
          mul_transaction1.pdest         = rn_is_in1.pdest;
          mul_transaction1.rob_index     = rn_is_in1.rob_index;
          mul_transaction1.rd_addr       = rn_is_in1.rd;

          mul_transaction1.order = rn_is_in1.order;
          mul_transaction1.instr = rn_is_in1.instr;
          mul_transaction1.rs1_addr = rn_is_in1.rs1;
          mul_transaction1.rs2_addr = rn_is_in1.rs2;
          mul_transaction1.pc = rn_is_in1.pc;
          mul_transaction1.pc_next = rn_is_in1.pc_next;
        end
        {mulhsu, mul_div_f7}: begin   //MULHSU

          mul_transaction1.valid           = 1'b1;
          mul_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          mul_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          mul_transaction1.paddr1          = rn_is_in1.paddr1;
          mul_transaction1.paddr2_exists   = 1'b1;
          mul_transaction1.paddr2          = rn_is_in1.paddr2;

          mul_transaction1.mul_operation = sig_uns_hi;
          mul_transaction1.pdest         = rn_is_in1.pdest;
          mul_transaction1.rob_index     = rn_is_in1.rob_index;
          mul_transaction1.rd_addr       = rn_is_in1.rd;

          mul_transaction1.order = rn_is_in1.order;
          mul_transaction1.instr = rn_is_in1.instr;
          mul_transaction1.rs1_addr = rn_is_in1.rs1;
          mul_transaction1.rs2_addr = rn_is_in1.rs2;
          mul_transaction1.pc = rn_is_in1.pc;
          mul_transaction1.pc_next = rn_is_in1.pc_next;
        end
        {mulhu, mul_div_f7}: begin   //MULHU

          mul_transaction1.valid           = 1'b1;
          mul_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            mul_transaction1.rs1_ready = 1'b1;
          end
          mul_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            mul_transaction1.rs2_ready = 1'b1;
          end
          mul_transaction1.paddr1          = rn_is_in1.paddr1;
          mul_transaction1.paddr2_exists   = 1'b1;
          mul_transaction1.paddr2          = rn_is_in1.paddr2;

          mul_transaction1.mul_operation = uns_uns_hi;
          mul_transaction1.pdest         = rn_is_in1.pdest;
          mul_transaction1.rob_index     = rn_is_in1.rob_index;
          mul_transaction1.rd_addr       = rn_is_in1.rd;

          mul_transaction1.order = rn_is_in1.order;
          mul_transaction1.instr = rn_is_in1.instr;
          mul_transaction1.rs1_addr = rn_is_in1.rs1;
          mul_transaction1.rs2_addr = rn_is_in1.rs2;
          mul_transaction1.pc = rn_is_in1.pc;
          mul_transaction1.pc_next = rn_is_in1.pc_next;
        end
        {div, mul_div_f7}: begin   //DIV

          div_transaction1.valid           = 1'b1;
          div_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          div_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          div_transaction1.paddr1          = rn_is_in1.paddr1;
          div_transaction1.paddr2_exists   = 1'b1;
          div_transaction1.paddr2          = rn_is_in1.paddr2;

          div_transaction1.div_operation = sig_div;
          div_transaction1.pdest         = rn_is_in1.pdest;
          div_transaction1.rob_index     = rn_is_in1.rob_index;
          div_transaction1.rd_addr       = rn_is_in1.rd;

          div_transaction1.order = rn_is_in1.order;
          div_transaction1.instr = rn_is_in1.instr;
          div_transaction1.rs1_addr = rn_is_in1.rs1;
          div_transaction1.rs2_addr = rn_is_in1.rs2;
          div_transaction1.pc = rn_is_in1.pc;
          div_transaction1.pc_next = rn_is_in1.pc_next;
        end
        {divu, mul_div_f7}: begin   //DIVU

          div_transaction1.valid           = 1'b1;
          div_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          div_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          div_transaction1.paddr1          = rn_is_in1.paddr1;
          div_transaction1.paddr2_exists   = 1'b1;
          div_transaction1.paddr2          = rn_is_in1.paddr2;

          div_transaction1.div_operation = uns_div;
          div_transaction1.pdest         = rn_is_in1.pdest;
          div_transaction1.rob_index     = rn_is_in1.rob_index;
          div_transaction1.rd_addr       = rn_is_in1.rd;

          div_transaction1.order = rn_is_in1.order;
          div_transaction1.instr = rn_is_in1.instr;
          div_transaction1.rs1_addr = rn_is_in1.rs1;
          div_transaction1.rs2_addr = rn_is_in1.rs2;
          div_transaction1.pc = rn_is_in1.pc;
          div_transaction1.pc_next = rn_is_in1.pc_next;
        end
        {rem, mul_div_f7}: begin   //REM

          div_transaction1.valid           = 1'b1;
          div_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          div_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          div_transaction1.paddr1          = rn_is_in1.paddr1;
          div_transaction1.paddr2_exists   = 1'b1;
          div_transaction1.paddr2          = rn_is_in1.paddr2;

          div_transaction1.div_operation = sig_rem;
          div_transaction1.pdest         = rn_is_in1.pdest;
          div_transaction1.rob_index     = rn_is_in1.rob_index;
          div_transaction1.rd_addr       = rn_is_in1.rd;

          div_transaction1.order = rn_is_in1.order;
          div_transaction1.instr = rn_is_in1.instr;
          div_transaction1.rs1_addr = rn_is_in1.rs1;
          div_transaction1.rs2_addr = rn_is_in1.rs2;
          div_transaction1.pc = rn_is_in1.pc;
          div_transaction1.pc_next = rn_is_in1.pc_next;
        end
        {remu, mul_div_f7}: begin   //REMU

          div_transaction1.valid           = 1'b1;
          div_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            div_transaction1.rs1_ready = 1'b1;
          end
          div_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            div_transaction1.rs2_ready = 1'b1;
          end
          div_transaction1.paddr1          = rn_is_in1.paddr1;
          div_transaction1.paddr2_exists   = 1'b1;
          div_transaction1.paddr2          = rn_is_in1.paddr2;

          div_transaction1.div_operation = uns_rem;
          div_transaction1.pdest         = rn_is_in1.pdest;
          div_transaction1.rob_index     = rn_is_in1.rob_index;
          div_transaction1.rd_addr       = rn_is_in1.rd;

          div_transaction1.order = rn_is_in1.order;
          div_transaction1.instr = rn_is_in1.instr;
          div_transaction1.rs1_addr = rn_is_in1.rs1;
          div_transaction1.rs2_addr = rn_is_in1.rs2;
          div_transaction1.pc = rn_is_in1.pc;
          div_transaction1.pc_next = rn_is_in1.pc_next;
        end
        default: begin    //INVALID
          alu_transaction1.valid    = 1'b0;
          mul_transaction1.valid    = 1'b0;
          div_transaction1.valid    = 1'b0;
          br_cmp_transaction1.valid = 1'b0;
        end
      endcase
    end
    else if(store_operation1) begin
      mem_transaction1.valid            = 1'b1;
      mem_transaction1.mem_base_paddr1  = rn_is_in1.paddr1;

      mem_transaction1.rs1_ready        = rn_is_in1.paddr1_ready;
      if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            mem_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            mem_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            mem_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            mem_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            mem_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            mem_transaction1.rs1_ready = 1'b1;
          end
      
      mem_transaction1.mem_src_paddr2   = rn_is_in1.paddr2;
      mem_transaction1.paddr2_exists    = 1'b1;

      mem_transaction1.rs2_ready        = rn_is_in1.paddr2_ready;
      if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            mem_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            mem_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            mem_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            mem_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            mem_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            mem_transaction1.rs2_ready = 1'b1;
          end

      mem_transaction1.pdest    = rn_is_in1.pdest;
      mem_transaction1.rd_addr  = rn_is_in1.rd;

      mem_transaction1.order    = rn_is_in1.order;
      mem_transaction1.instr    = rn_is_in1.instr;
      mem_transaction1.rs1_addr = rn_is_in1.rs1;
      mem_transaction1.rs2_addr = rn_is_in1.rs2;
      mem_transaction1.pc       = rn_is_in1.pc;
      mem_transaction1.pc_next  = rn_is_in1.pc_next;

      instruction_to_push1.word = rn_is_in1.instr;
      mem_transaction1.mem_rmask = '0;

      mem_transaction1.mem_funct3 = instruction_to_push1.s_type.funct3;
      mem_transaction1.mem_imm[11:5] = instruction_to_push1.s_type.imm_s_top;
      mem_transaction1.mem_imm[4:0]  = instruction_to_push1.s_type.imm_s_bot;

      mem_transaction1.rob_index = rn_is_in1.rob_index;

      mem_transaction1.is_store = 1'b1;
    end
    else if(load_operation1) begin
      mem_transaction1.valid            = 1'b1;
      mem_transaction1.mem_base_paddr1  = rn_is_in1.paddr1;

      mem_transaction1.rs1_ready        = rn_is_in1.paddr1_ready;
      if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            mem_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            mem_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            mem_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            mem_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            mem_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            mem_transaction1.rs1_ready = 1'b1;
          end
      
      mem_transaction1.paddr2_exists    = 1'b0;

      mem_transaction1.pdest    = rn_is_in1.pdest;
      mem_transaction1.rd_addr  = rn_is_in1.rd;

      mem_transaction1.order    = rn_is_in1.order;
      mem_transaction1.instr    = rn_is_in1.instr;
      mem_transaction1.rs1_addr = rn_is_in1.rs1;
      mem_transaction1.rs2_addr = rn_is_in1.rs2;
      mem_transaction1.pc       = rn_is_in1.pc;
      mem_transaction1.pc_next  = rn_is_in1.pc_next;

      instruction_to_push1.word = rn_is_in1.instr;
      mem_transaction1.mem_wmask = '0;

      mem_transaction1.mem_funct3    = instruction_to_push1.i_type.funct3;
      mem_transaction1.mem_imm[11:0] = instruction_to_push1.i_type.i_imm;

      mem_transaction1.rob_index = rn_is_in1.rob_index;

      mem_transaction1.is_store = 1'b0;
    end
    else if(jal_operation1) begin
      br_cmp_transaction1.valid           = 1'b1;
      br_cmp_transaction1.rs1_ready       = 1'b1;
      br_cmp_transaction1.rs2_ready       = 1'b1;
      br_cmp_transaction1.paddr2_exists   = 1'b0;

      br_cmp_transaction1.is_branch        = 1'b0; //cmp
      br_cmp_transaction1.is_jal           = 1'b1;
      br_cmp_transaction1.jal_imm[20:0] = rn_is_in1.imm[20:0];
      br_cmp_transaction1.pdest            = rn_is_in1.pdest;
      br_cmp_transaction1.rob_index        = rn_is_in1.rob_index;
      br_cmp_transaction1.rd_addr          = rn_is_in1.rd;

      br_cmp_transaction1.order = rn_is_in1.order;
      br_cmp_transaction1.instr = rn_is_in1.instr;
      br_cmp_transaction1.pc = rn_is_in1.pc;
      br_cmp_transaction1.pc_next = rn_is_in1.pc_next;
    end
    else if(jalr_operation1) begin
      br_cmp_transaction1.branch_prediction = rn_is_in1.branch_prediction;

      br_cmp_transaction1.valid           = 1'b1;
      br_cmp_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
      if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
      br_cmp_transaction1.rs2_ready       = 1'b1;

      br_cmp_transaction1.paddr1          = rn_is_in1.paddr1;
      br_cmp_transaction1.paddr2_exists   = 1'b0;

      br_cmp_transaction1.is_branch        = 1'b0; //cmp
      br_cmp_transaction1.is_jalr          = 1'b1;
      br_cmp_transaction1.paddr1           = rn_is_in1.paddr1;
      br_cmp_transaction1.br_cmp_imm[11:0] = rn_is_in1.imm[11:0];
      br_cmp_transaction1.pdest            = rn_is_in1.pdest;
      br_cmp_transaction1.rob_index        = rn_is_in1.rob_index;
      br_cmp_transaction1.rd_addr          = rn_is_in1.rd;

      br_cmp_transaction1.order = rn_is_in1.order;
      br_cmp_transaction1.instr = rn_is_in1.instr;
      br_cmp_transaction1.rs1_addr = rn_is_in1.rs1;
      br_cmp_transaction1.pc = rn_is_in1.pc;
      br_cmp_transaction1.pc_next = rn_is_in1.pc_next;
    end
    else if(br_operation1) begin   // Branch operation
    br_cmp_transaction1.branch_prediction = rn_is_in1.branch_prediction;
      unique case(rn_is_in1.funct3)
        beq: begin
          br_cmp_transaction1.valid           = 1'b1;
          br_cmp_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          br_cmp_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          br_cmp_transaction1.paddr1          = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2_exists   = 1'b1;
          br_cmp_transaction1.paddr2          = rn_is_in1.paddr2;

          br_cmp_transaction1.is_branch        = 1'b1; //cmp
          br_cmp_transaction1.cmp_operation    = beq;
          br_cmp_transaction1.paddr1           = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2           = rn_is_in1.paddr2;
          br_cmp_transaction1.br_cmp_imm[11:0] = '0;
          br_cmp_transaction1.br_offset[31:0] = rn_is_in1.imm[31:0];
          br_cmp_transaction1.pdest            = rn_is_in1.pdest;
          br_cmp_transaction1.rob_index        = rn_is_in1.rob_index;
          br_cmp_transaction1.rd_addr          = rn_is_in1.rd;

          br_cmp_transaction1.order = rn_is_in1.order;
          br_cmp_transaction1.instr = rn_is_in1.instr;
          br_cmp_transaction1.rs1_addr = rn_is_in1.rs1;
          br_cmp_transaction1.rs2_addr = rn_is_in1.rs2;
          br_cmp_transaction1.pc = rn_is_in1.pc;
          br_cmp_transaction1.pc_next = rn_is_in1.pc_next;
        end
        bne: begin
          br_cmp_transaction1.valid           = 1'b1;
          br_cmp_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          br_cmp_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          br_cmp_transaction1.paddr1          = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2_exists   = 1'b1;
          br_cmp_transaction1.paddr2          = rn_is_in1.paddr2;

          br_cmp_transaction1.is_branch        = 1'b1; //cmp
          br_cmp_transaction1.cmp_operation    = bne;
          br_cmp_transaction1.paddr1           = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2           = rn_is_in1.paddr2;
          br_cmp_transaction1.br_cmp_imm[11:0] = '0;
          br_cmp_transaction1.br_offset[31:0] = rn_is_in1.imm[31:0];
          br_cmp_transaction1.pdest            = rn_is_in1.pdest;
          br_cmp_transaction1.rob_index        = rn_is_in1.rob_index;
          br_cmp_transaction1.rd_addr          = rn_is_in1.rd;

          br_cmp_transaction1.order = rn_is_in1.order;
          br_cmp_transaction1.instr = rn_is_in1.instr;
          br_cmp_transaction1.rs1_addr = rn_is_in1.rs1;
          br_cmp_transaction1.rs2_addr = rn_is_in1.rs2;
          br_cmp_transaction1.pc = rn_is_in1.pc;
          br_cmp_transaction1.pc_next = rn_is_in1.pc_next;
        end
        blt: begin
          br_cmp_transaction1.valid           = 1'b1;
          br_cmp_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          br_cmp_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          br_cmp_transaction1.paddr1          = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2_exists   = 1'b1;
          br_cmp_transaction1.paddr2          = rn_is_in1.paddr2;

          br_cmp_transaction1.is_branch        = 1'b1; //cmp
          br_cmp_transaction1.cmp_operation    = blt;
          br_cmp_transaction1.paddr1           = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2           = rn_is_in1.paddr2;
          br_cmp_transaction1.br_cmp_imm[11:0] = '0;
          br_cmp_transaction1.br_offset[31:0] = rn_is_in1.imm[31:0];
          br_cmp_transaction1.pdest            = rn_is_in1.pdest;
          br_cmp_transaction1.rob_index        = rn_is_in1.rob_index;
          br_cmp_transaction1.rd_addr          = rn_is_in1.rd;

          br_cmp_transaction1.order = rn_is_in1.order;
          br_cmp_transaction1.instr = rn_is_in1.instr;
          br_cmp_transaction1.rs1_addr = rn_is_in1.rs1;
          br_cmp_transaction1.rs2_addr = rn_is_in1.rs2;
          br_cmp_transaction1.pc = rn_is_in1.pc;
          br_cmp_transaction1.pc_next = rn_is_in1.pc_next;
        end
        bge: begin
          br_cmp_transaction1.valid           = 1'b1;
          br_cmp_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          br_cmp_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          br_cmp_transaction1.paddr1          = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2_exists   = 1'b1;
          br_cmp_transaction1.paddr2          = rn_is_in1.paddr2;

          br_cmp_transaction1.is_branch        = 1'b1; //cmp
          br_cmp_transaction1.cmp_operation    = bge;
          br_cmp_transaction1.paddr1           = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2           = rn_is_in1.paddr2;
          br_cmp_transaction1.br_cmp_imm[11:0] = '0;
          br_cmp_transaction1.br_offset[31:0] = rn_is_in1.imm[31:0];
          br_cmp_transaction1.pdest            = rn_is_in1.pdest;
          br_cmp_transaction1.rob_index        = rn_is_in1.rob_index;
          br_cmp_transaction1.rd_addr          = rn_is_in1.rd;

          br_cmp_transaction1.order = rn_is_in1.order;
          br_cmp_transaction1.instr = rn_is_in1.instr;
          br_cmp_transaction1.rs1_addr = rn_is_in1.rs1;
          br_cmp_transaction1.rs2_addr = rn_is_in1.rs2;
          br_cmp_transaction1.pc = rn_is_in1.pc;
          br_cmp_transaction1.pc_next = rn_is_in1.pc_next;
        end
        bltu: begin
          br_cmp_transaction1.valid           = 1'b1;
          br_cmp_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          br_cmp_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          br_cmp_transaction1.paddr1          = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2_exists   = 1'b1;
          br_cmp_transaction1.paddr2          = rn_is_in1.paddr2;

          br_cmp_transaction1.is_branch        = 1'b1; //cmp
          br_cmp_transaction1.cmp_operation    = bltu;
          br_cmp_transaction1.paddr1           = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2           = rn_is_in1.paddr2;
          br_cmp_transaction1.br_cmp_imm[11:0] = '0;
          br_cmp_transaction1.br_offset[31:0] = rn_is_in1.imm[31:0];
          br_cmp_transaction1.pdest            = rn_is_in1.pdest;
          br_cmp_transaction1.rob_index        = rn_is_in1.rob_index;
          br_cmp_transaction1.rd_addr          = rn_is_in1.rd;

          br_cmp_transaction1.order = rn_is_in1.order;
          br_cmp_transaction1.instr = rn_is_in1.instr;
          br_cmp_transaction1.rs1_addr = rn_is_in1.rs1;
          br_cmp_transaction1.rs2_addr = rn_is_in1.rs2;
          br_cmp_transaction1.pc = rn_is_in1.pc;
          br_cmp_transaction1.pc_next = rn_is_in1.pc_next;
        end
        bgeu: begin
          br_cmp_transaction1.valid           = 1'b1;
          br_cmp_transaction1.rs1_ready       = rn_is_in1.paddr1_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr1) begin
            br_cmp_transaction1.rs1_ready = 1'b1;
          end
          br_cmp_transaction1.rs2_ready       = rn_is_in1.paddr2_ready;
          if(wb_rn_status1 && wb_rn_paddr1 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status0 && wb_rn_paddr0 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status2 && wb_rn_paddr2 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status3 && wb_rn_paddr3 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status4 && wb_rn_paddr4 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          else if(wb_rn_status5 && wb_rn_paddr5 == rn_is_in1.paddr2) begin
            br_cmp_transaction1.rs2_ready = 1'b1;
          end
          br_cmp_transaction1.paddr1          = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2_exists   = 1'b1;
          br_cmp_transaction1.paddr2          = rn_is_in1.paddr2;

          br_cmp_transaction1.is_branch        = 1'b1; //cmp
          br_cmp_transaction1.cmp_operation    = bgeu;
          br_cmp_transaction1.paddr1           = rn_is_in1.paddr1;
          br_cmp_transaction1.paddr2           = rn_is_in1.paddr2;
          br_cmp_transaction1.br_cmp_imm[11:0] = '0;
          br_cmp_transaction1.br_offset[31:0] = rn_is_in1.imm[31:0];
          br_cmp_transaction1.pdest            = rn_is_in1.pdest;
          br_cmp_transaction1.rob_index        = rn_is_in1.rob_index;
          br_cmp_transaction1.rd_addr          = rn_is_in1.rd;

          br_cmp_transaction1.order = rn_is_in1.order;
          br_cmp_transaction1.instr = rn_is_in1.instr;
          br_cmp_transaction1.rs1_addr = rn_is_in1.rs1;
          br_cmp_transaction1.rs2_addr = rn_is_in1.rs2;
          br_cmp_transaction1.pc = rn_is_in1.pc;
          br_cmp_transaction1.pc_next = rn_is_in1.pc_next;
        end
        default: begin
          br_cmp_transaction1 = '0;
        end
      endcase
    end
    //br1_rsqueue_we1     = '0;

    alu_stall0 = alu_transaction0.valid && (alu1_rsqueue_full || alu1_rsqueue_almost_full);
    mul_stall0 = mul_transaction0.valid && (mul1_rsqueue_full || mul1_rsqueue_almost_full);
    div_stall0 = div_transaction0.valid && (div1_rsqueue_full || div1_rsqueue_almost_full);
    br_stall0  = br_cmp_transaction0.valid && (br1_rsqueue_full || br1_rsqueue_almost_full);
    mem_stall0 = mem_transaction0.valid && (mem1_rsqueue_full || mem1_rsqueue_almost_full);

    alu_stall1 = alu_transaction1.valid && (alu1_rsqueue_almost_full || alu1_rsqueue_full);
    mul_stall1 = mul_transaction1.valid && (mul1_rsqueue_almost_full || mul1_rsqueue_full);
    div_stall1 = div_transaction1.valid && (div1_rsqueue_almost_full || div1_rsqueue_full);
    br_stall1  = br_cmp_transaction1.valid && (br1_rsqueue_almost_full || br1_rsqueue_full);
    mem_stall1 = mem_transaction1.valid && (mem1_rsqueue_almost_full || mem1_rsqueue_full);
// HHHHHHHHHHHHHHHHHHHHHHHHHHHHEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEERRRRRRRRRRRRRRRRRRRRRRRRRRRRRREEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEE
// HHHHHHHHHHHHHHHHHHHHHHHHHHHHEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEERRRRRRRRRRRRRRRRRRRRRRRRRRRRRREEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEE
// HHHHHHHHHHHHHHHHHHHHHHHHHHHHEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEERRRRRRRRRRRRRRRRRRRRRRRRRRRRRREEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEE

    issue_stall = (((imm_operation0 && rn_is_in0.funct3 != slt && rn_is_in0.funct3 != sltu) || (reg_operation0 && rn_is_in0.funct3 != slt && rn_is_in0.funct3 != sltu)) && alu_stall0) || (((imm_operation1 && rn_is_in1.funct3 != slt && rn_is_in1.funct3 != sltu) || (reg_operation1 && rn_is_in1.funct3 != slt && rn_is_in1.funct3 != sltu)) && alu_stall1) || (mul_stall0 && mult_div_operation0) || (mul_stall1 && mult_div_operation1) || (div_stall0 && mult_div_operation1) || (div_stall1 && mult_div_operation1) || br_stall0 || br_stall1 || (mem_stall0 && (store_operation0 || load_operation0)) || (mem_stall1 && (store_operation1 || load_operation1)); 

    alu1_rsqueue_wdata0 = alu_transaction0;
    mul1_rsqueue_wdata0 = mul_transaction0;
    div1_rsqueue_wdata0 = div_transaction0;
    br1_rsqueue_wdata0  = br_cmp_transaction0;
    mem1_rsqueue_wdata0 = mem_transaction0;

    alu1_rsqueue_we0 = alu_transaction0.valid    && !alu1_rsqueue_full && !issue_stall;
    mul1_rsqueue_we0 = mul_transaction0.valid    && !mul1_rsqueue_full && !issue_stall;
    div1_rsqueue_we0 = div_transaction0.valid    && !div1_rsqueue_full && !issue_stall;
    br1_rsqueue_we0  = br_cmp_transaction0.valid && !br1_rsqueue_full && !issue_stall;
    mem1_rsqueue_we0 = mem_transaction0.valid    && !mem1_rsqueue_full && !issue_stall;

    alu1_rsqueue_wdata1 = alu_transaction1;
    mul1_rsqueue_wdata1 = mul_transaction1;
    div1_rsqueue_wdata1 = div_transaction1;
    br1_rsqueue_wdata1  = br_cmp_transaction1;
    mem1_rsqueue_wdata1 = mem_transaction1;

    alu1_rsqueue_we1 = alu_transaction1.valid    && !alu1_rsqueue_almost_full && !issue_stall;
    mul1_rsqueue_we1 = mul_transaction1.valid    && !mul1_rsqueue_almost_full && !issue_stall;
    div1_rsqueue_we1 = div_transaction1.valid    && !div1_rsqueue_almost_full && !issue_stall;
    br1_rsqueue_we1  = br_cmp_transaction1.valid && !br1_rsqueue_almost_full && !issue_stall;
    mem1_rsqueue_we1 = mem_transaction1.valid    && !mem1_rsqueue_almost_full && !issue_stall;

  end

endmodule

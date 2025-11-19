module issue
import centralized_params::*;
import rv32i_types::*;
(
  input  rn_is_t   rn_is_in,

  output logic                         alu1_rsqueue_we,
  output logic [ALU1_RES_Q_WIDTH-1:0]  alu1_rsqueue_wdata,
  input  logic                         alu1_rsqueue_full,

  output logic                         mul1_rsqueue_we,
  output logic [MUL1_RES_Q_WIDTH-1:0]  mul1_rsqueue_wdata,
  input  logic                         mul1_rsqueue_full,

  output logic                         div1_rsqueue_we,
  output logic [DIV1_RES_Q_WIDTH-1:0]  div1_rsqueue_wdata,
  input  logic                         div1_rsqueue_full,

  output logic                         br1_rsqueue_we,
  output logic [BR1_RES_Q_WIDTH-1:0]   br1_rsqueue_wdata,
  input  logic                         br1_rsqueue_full,

  output logic                         mem1_rsqueue_we,
  output logic [MEM1_RES_Q_WIDTH-1:0]  mem1_rsqueue_wdata,
  input  logic                         mem1_rsqueue_full,

  output logic     issue_stall,

  input logic wb_rd_status,
  input logic [PADDR_WIDTH-1:0] wb_rd_paddr
  
);



  logic  lui_operation;
  logic  auipc_operation;
  logic  reg_operation;
  logic  imm_operation;
  logic  arithmetic_operation;
  logic  regular_alu_operation;
  logic  sub_sra_operation;
  logic  mult_div_operation;
  logic  store_operation;
  logic  load_operation;
  logic  jal_operation;
  logic  jalr_operation;
  logic  br_operation;
  
  assign lui_operation         = rn_is_in.opcode == op_lui;
  assign auipc_operation       = rn_is_in.opcode == op_auipc;
  assign reg_operation         = rn_is_in.opcode == op_reg;
  assign imm_operation         = rn_is_in.opcode == op_imm;
  assign arithmetic_operation  = reg_operation || imm_operation;
  assign regular_alu_operation = rn_is_in.funct7 == base_f7;
  assign sub_sra_operation     = rn_is_in.funct7 == sub_sra_f7;
  assign mult_div_operation    = rn_is_in.funct7 == mul_div_f7;
  assign store_operation       = rn_is_in.opcode == op_store;
  assign load_operation        = rn_is_in.opcode == op_load;
  assign jal_operation         = rn_is_in.opcode == op_jal;
  assign jalr_operation         = rn_is_in.opcode == op_jalr;
  assign br_operation         = rn_is_in.opcode == op_br;

  alu_transaction_t    alu_transaction;
  mul_transaction_t    mul_transaction;
  div_transaction_t    div_transaction;
  br_cmp_transaction_t br_cmp_transaction;
  mem_transaction_t    mem_transaction;

  //assign issue_stall = alu1_rsqueue_full | mul1_rsqueue_full | div1_rsqueue_full | br1_rsqueue_full;

  // Just to get rid of lint warning for now
  logic temp;
  assign temp = br1_rsqueue_full;

  logic  alu_stall;
  logic  mul_stall;
  logic  div_stall;
  logic  br_stall;
  logic  mem_stall;

  assign alu_stall = alu_transaction.valid && alu1_rsqueue_full;
  assign mul_stall = mul_transaction.valid && mul1_rsqueue_full;
  assign div_stall = div_transaction.valid && div1_rsqueue_full;
  assign br_stall  = br_cmp_transaction.valid && br1_rsqueue_full;
  assign mem_stall = mem_transaction.valid && mem1_rsqueue_full;

  assign issue_stall = alu_stall || mul_stall || div_stall || br_stall || mem_stall; 
  //can be optimized if compared individual bits of opcode

  instr_t instruction_to_push;

  
  always_comb begin
    alu1_rsqueue_we    = '0;
    mul1_rsqueue_we    = '0;
    div1_rsqueue_we    = '0;
    br1_rsqueue_we     = '0;
    br1_rsqueue_wdata  = '0;
    mem1_rsqueue_we    = '0;

    alu_transaction    = '0;
    mul_transaction    = '0;
    div_transaction    = '0;
    br_cmp_transaction = '0;
    mem_transaction    = '0;

    instruction_to_push = '0;


    if(lui_operation) begin   //LUI

      alu_transaction.valid           = 1'b1;
      alu_transaction.rs1_ready       = 1'b1;
      alu_transaction.rs2_ready       = 1'b1;
      alu_transaction.paddr1          = '0;
      alu_transaction.paddr2_exists   = 1'b0;
      alu_transaction.paddr2          = '0;
      
      alu_transaction.alu_operation   = '0;
      alu_transaction.pdest           = rn_is_in.pdest;
      alu_transaction.rd_addr         = rn_is_in.rd;
      alu_transaction.is_alu_imm      = 1'b0;
      alu_transaction.alu_t_imm       = rn_is_in.imm[31:12];
      alu_transaction.is_auipc        = 1'b0;
      alu_transaction.is_lui          = 1'b1;
      alu_transaction.rob_index       = rn_is_in.rob_index;
      // alu_transaction.pc              = '0;

      alu_transaction.order = rn_is_in.order;
      alu_transaction.instr = rn_is_in.instr;
      alu_transaction.rs1_addr = rn_is_in.rs1;
      alu_transaction.rs2_addr = rn_is_in.rs2;
      alu_transaction.pc = rn_is_in.pc;
      alu_transaction.pc_next = rn_is_in.pc_next;
    end
    else if(auipc_operation) begin  //AUIPC

      alu_transaction.valid           = 1'b1;
      alu_transaction.rs1_ready       = 1'b1;
      alu_transaction.rs2_ready       = 1'b1;
      alu_transaction.paddr1          = '0;
      alu_transaction.paddr2_exists   = 1'b0;
      alu_transaction.paddr2          = '0;

      alu_transaction.alu_operation   = '0;
      alu_transaction.pdest           = rn_is_in.pdest;
      alu_transaction.rd_addr         = rn_is_in.rd;
      alu_transaction.is_alu_imm      = 1'b0;
      alu_transaction.alu_t_imm       = rn_is_in.imm[31:12];
      alu_transaction.is_auipc        = 1'b1;
      alu_transaction.is_lui          = 1'b0;
      alu_transaction.rob_index       = rn_is_in.rob_index;
      alu_transaction.pc              = rn_is_in.pc;

      alu_transaction.order = rn_is_in.order;
      alu_transaction.instr = rn_is_in.instr;
      alu_transaction.rs1_addr = rn_is_in.rs1;
      alu_transaction.rs2_addr = rn_is_in.rs2;
      alu_transaction.pc = rn_is_in.pc;
      alu_transaction.pc_next = rn_is_in.pc_next;
    end
    else if(imm_operation) begin
      unique case(rn_is_in.funct3)
        add: begin   //ADDI
          alu_transaction.valid           = 1'b1;
          alu_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            alu_transaction.rs1_ready = 1'b1;
          end
          alu_transaction.rs2_ready       = 1'b1;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            alu_transaction.rs2_ready = 1'b1;
          end
          alu_transaction.paddr1          = rn_is_in.paddr1;
          alu_transaction.paddr2_exists   = 1'b0;
          alu_transaction.paddr2          = '0;

          alu_transaction.alu_operation   = alu_add;
          alu_transaction.pdest           = rn_is_in.pdest;
          alu_transaction.rd_addr         = rn_is_in.rd;
          alu_transaction.is_alu_imm      = 1'b1;
          alu_transaction.alu_t_imm[11:0] = rn_is_in.imm[11:0];
          alu_transaction.is_auipc        = 1'b0;
          alu_transaction.is_lui          = 1'b0;
          alu_transaction.rob_index       = rn_is_in.rob_index;
          // alu_transaction.pc              = '0;

          alu_transaction.order = rn_is_in.order;
          alu_transaction.instr = rn_is_in.instr;
          alu_transaction.rs1_addr = rn_is_in.rs1;
          alu_transaction.rs2_addr = rn_is_in.rs2;
          alu_transaction.pc = rn_is_in.pc;
          alu_transaction.pc_next = rn_is_in.pc_next;
        end
        sll: begin   //SLLI

          alu_transaction.valid           = 1'b1;
          alu_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            alu_transaction.rs1_ready = 1'b1;
          end
          alu_transaction.rs2_ready       = 1'b1;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            alu_transaction.rs2_ready = 1'b1;
          end
          alu_transaction.paddr1          = rn_is_in.paddr1;
          alu_transaction.paddr2_exists   = 1'b0;
          alu_transaction.paddr2          = '0;

          alu_transaction.alu_operation   = alu_sll;
          alu_transaction.pdest           = rn_is_in.pdest;
          alu_transaction.rd_addr         = rn_is_in.rd;
          alu_transaction.is_alu_imm      = 1'b1;
          alu_transaction.alu_t_imm[11:0] = rn_is_in.imm[11:0];
          alu_transaction.is_auipc        = 1'b0;
          alu_transaction.is_lui          = 1'b0;
          alu_transaction.rob_index       = rn_is_in.rob_index;
          // alu_transaction.pc              = '0;

          alu_transaction.order = rn_is_in.order;
          alu_transaction.instr = rn_is_in.instr;
          alu_transaction.rs1_addr = rn_is_in.rs1;
          alu_transaction.rs2_addr = rn_is_in.rs2;
          alu_transaction.pc = rn_is_in.pc;
          alu_transaction.pc_next = rn_is_in.pc_next;
        end
        sr: begin   //SRLI,//SRAI

          alu_transaction.valid           = 1'b1;
          alu_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            alu_transaction.rs1_ready = 1'b1;
          end
          alu_transaction.rs2_ready       = 1'b1;
          alu_transaction.paddr1          = rn_is_in.paddr1;
          alu_transaction.paddr2_exists   = 1'b0;
          alu_transaction.paddr2          = '0;
          
          alu_transaction.pdest           = rn_is_in.pdest;
          alu_transaction.rd_addr         = rn_is_in.rd;
          alu_transaction.is_alu_imm      = 1'b1;
          alu_transaction.alu_t_imm[4:0] = rn_is_in.imm[4:0];
          alu_transaction.is_auipc        = 1'b0;
          alu_transaction.is_lui          = 1'b0;
          alu_transaction.rob_index       = rn_is_in.rob_index;
          // alu_transaction.pc              = '0;

          if(rn_is_in.funct7 == sub_sra_f7) //SRAI
            alu_transaction.alu_operation   = alu_sra;
          else                              //SRLI
            alu_transaction.alu_operation   = alu_srl;

          alu_transaction.order = rn_is_in.order;
          alu_transaction.instr = rn_is_in.instr;
          alu_transaction.rs1_addr = rn_is_in.rs1;
          alu_transaction.rs2_addr = rn_is_in.rs2;
          alu_transaction.pc = rn_is_in.pc;
          alu_transaction.pc_next = rn_is_in.pc_next;     
        end
        axor: begin   //XORI
          alu_transaction.valid           = 1'b1;
          alu_transaction.alu_operation   = alu_xor;
          alu_transaction.paddr1          = rn_is_in.paddr1;
          alu_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            alu_transaction.rs1_ready = 1'b1;
          end
          alu_transaction.paddr2          = '0;
          alu_transaction.pdest           = rn_is_in.pdest;
          alu_transaction.rd_addr         = rn_is_in.rd;
          alu_transaction.is_alu_imm      = 1'b1;
          alu_transaction.alu_t_imm[11:0] = rn_is_in.imm[11:0];
          alu_transaction.is_auipc        = 1'b0;
          alu_transaction.is_lui          = 1'b0;
          alu_transaction.rob_index       = rn_is_in.rob_index;
          // alu_transaction.pc              = '0;

          alu_transaction.order = rn_is_in.order;
          alu_transaction.instr = rn_is_in.instr;
          alu_transaction.rs1_addr = rn_is_in.rs1;
          alu_transaction.rs2_addr = rn_is_in.rs2;
          alu_transaction.pc = rn_is_in.pc;
          alu_transaction.pc_next = rn_is_in.pc_next;
        end
        aor: begin   //ORI

          alu_transaction.valid           = 1'b1;
          alu_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            alu_transaction.rs1_ready = 1'b1;
          end
          alu_transaction.rs2_ready       = 1'b1;
          alu_transaction.paddr1          = rn_is_in.paddr1;
          alu_transaction.paddr2_exists   = 1'b0;
          alu_transaction.paddr2          = '0;

          alu_transaction.alu_operation   = alu_or;
          alu_transaction.pdest           = rn_is_in.pdest;
          alu_transaction.rd_addr         = rn_is_in.rd;
          alu_transaction.is_alu_imm      = 1'b1;
          alu_transaction.alu_t_imm[11:0] = rn_is_in.imm[11:0];
          alu_transaction.is_auipc        = 1'b0;
          alu_transaction.is_lui          = 1'b0;
          alu_transaction.rob_index       = rn_is_in.rob_index;
          // alu_transaction.pc              = '0;

          alu_transaction.order = rn_is_in.order;
          alu_transaction.instr = rn_is_in.instr;
          alu_transaction.rs1_addr = rn_is_in.rs1;
          alu_transaction.rs2_addr = rn_is_in.rs2;
          alu_transaction.pc = rn_is_in.pc;
          alu_transaction.pc_next = rn_is_in.pc_next;
        end
        aand: begin   //ANDI

          alu_transaction.valid           = 1'b1;
          alu_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            alu_transaction.rs1_ready = 1'b1;
          end
          alu_transaction.rs2_ready       = 1'b1;
          alu_transaction.paddr1          = rn_is_in.paddr1;
          alu_transaction.paddr2_exists   = 1'b0;
          alu_transaction.paddr2          = '0;

          alu_transaction.alu_operation   = alu_and;
          alu_transaction.pdest           = rn_is_in.pdest;
          alu_transaction.rd_addr         = rn_is_in.rd;
          alu_transaction.is_alu_imm      = 1'b1;
          alu_transaction.alu_t_imm[11:0] = rn_is_in.imm[11:0];
          alu_transaction.is_auipc        = 1'b0;
          alu_transaction.is_lui          = 1'b0;
          alu_transaction.rob_index       = rn_is_in.rob_index;
          // alu_transaction.pc              = '0;

          alu_transaction.order = rn_is_in.order;
          alu_transaction.instr = rn_is_in.instr;
          alu_transaction.rs1_addr = rn_is_in.rs1;
          alu_transaction.rs2_addr = rn_is_in.rs2;
          alu_transaction.pc = rn_is_in.pc;
          alu_transaction.pc_next = rn_is_in.pc_next;
        end
        slt: begin   //SLTI

          br_cmp_transaction.valid            = 1'b1;
          br_cmp_transaction.rs1_ready        = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            br_cmp_transaction.rs1_ready = 1'b1;
          end
          br_cmp_transaction.rs2_ready        = 1'b1;
          br_cmp_transaction.paddr1           = rn_is_in.paddr1;
          br_cmp_transaction.paddr2_exists    = 1'b0;
          br_cmp_transaction.paddr2           = '0;

          br_cmp_transaction.is_branch        = 1'b0; //cmp
          br_cmp_transaction.slt_type         = slti_oper;
          br_cmp_transaction.cmp_operation    = blt;
          br_cmp_transaction.paddr1           = rn_is_in.paddr1;

          br_cmp_transaction.paddr2           = '0;
          br_cmp_transaction.br_cmp_imm[11:0] = rn_is_in.imm[11:0];
          br_cmp_transaction.pdest            = rn_is_in.pdest;
          br_cmp_transaction.rd_addr          = rn_is_in.rd;
          br_cmp_transaction.rob_index        = rn_is_in.rob_index;

          br_cmp_transaction.order = rn_is_in.order;
          br_cmp_transaction.instr = rn_is_in.instr;
          br_cmp_transaction.rs1_addr = rn_is_in.rs1;
          br_cmp_transaction.rs2_addr = rn_is_in.rs2;
          br_cmp_transaction.pc = rn_is_in.pc;
          br_cmp_transaction.pc_next = rn_is_in.pc_next;
        end
        sltu: begin   //SLTIU

          br_cmp_transaction.valid            = 1'b1;
          br_cmp_transaction.rs1_ready        = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            br_cmp_transaction.rs1_ready = 1'b1;
          end
          br_cmp_transaction.rs2_ready        = 1'b1;
          br_cmp_transaction.paddr1           = rn_is_in.paddr1;
          br_cmp_transaction.paddr2_exists    = 1'b0;
          br_cmp_transaction.paddr2           = '0;

          br_cmp_transaction.is_branch        = 1'b0; //cmp
          br_cmp_transaction.slt_type         = sltiu_oper;
          br_cmp_transaction.cmp_operation    = bltu;
          br_cmp_transaction.paddr1           = rn_is_in.paddr1;
          br_cmp_transaction.paddr2           = '0;
          br_cmp_transaction.br_cmp_imm[11:0] = rn_is_in.imm[11:0];
          br_cmp_transaction.pdest            = rn_is_in.pdest;
          br_cmp_transaction.rd_addr             = rn_is_in.rd;
          br_cmp_transaction.rob_index       = rn_is_in.rob_index;

          br_cmp_transaction.order = rn_is_in.order;
          br_cmp_transaction.instr = rn_is_in.instr;
          br_cmp_transaction.rs1_addr = rn_is_in.rs1;
          br_cmp_transaction.rs2_addr = rn_is_in.rs2;
          br_cmp_transaction.pc = rn_is_in.pc;
          br_cmp_transaction.pc_next = rn_is_in.pc_next;
        end
        default: begin   //INVALID
          alu_transaction.valid    = 1'b0;
          mul_transaction.valid    = 1'b0;
          div_transaction.valid    = 1'b0;
          br_cmp_transaction.valid = 1'b0;
        end
      endcase
    end
    else if(reg_operation) begin
      unique case({rn_is_in.funct3, rn_is_in.funct7})
        {add, base_f7}: begin   //ADD

          alu_transaction.valid           = 1'b1;
          alu_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            alu_transaction.rs1_ready = 1'b1;
          end
          alu_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            alu_transaction.rs2_ready = 1'b1;
          end
          alu_transaction.paddr1          = rn_is_in.paddr1;
          alu_transaction.paddr2_exists   = 1'b1;
          alu_transaction.paddr2          = rn_is_in.paddr2;

          alu_transaction.alu_operation = alu_add;
          alu_transaction.pdest         = rn_is_in.pdest;
          alu_transaction.rd_addr       = rn_is_in.rd;
          alu_transaction.is_alu_imm    = 1'b0;
          alu_transaction.alu_t_imm     = '0;
          alu_transaction.is_auipc      = 1'b0;
          alu_transaction.is_lui        = 1'b0;
          alu_transaction.rob_index     = rn_is_in.rob_index;
          // alu_transaction.pc            = '0;

          alu_transaction.order = rn_is_in.order;
          alu_transaction.instr = rn_is_in.instr;
          alu_transaction.rs1_addr = rn_is_in.rs1;
          alu_transaction.rs2_addr = rn_is_in.rs2;
          alu_transaction.pc = rn_is_in.pc;
          alu_transaction.pc_next = rn_is_in.pc_next;
        end
        {add, sub_sra_f7}: begin   //SUB

          alu_transaction.valid           = 1'b1;
          alu_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            alu_transaction.rs1_ready = 1'b1;
          end
          alu_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            alu_transaction.rs2_ready = 1'b1;
          end
          alu_transaction.paddr1          = rn_is_in.paddr1;
          alu_transaction.paddr2_exists   = 1'b1;
          alu_transaction.paddr2          = rn_is_in.paddr2;
          
          alu_transaction.alu_operation = alu_sub;
          alu_transaction.pdest         = rn_is_in.pdest;
          alu_transaction.rd_addr       = rn_is_in.rd;
          alu_transaction.is_alu_imm    = 1'b0;
          alu_transaction.alu_t_imm     = '0;
          alu_transaction.is_auipc      = 1'b0;
          alu_transaction.is_lui        = 1'b0;
          alu_transaction.rob_index     = rn_is_in.rob_index;
          // alu_transaction.pc            = '0;

          alu_transaction.order = rn_is_in.order;
          alu_transaction.instr = rn_is_in.instr;
          alu_transaction.rs1_addr = rn_is_in.rs1;
          alu_transaction.rs2_addr = rn_is_in.rs2;
          alu_transaction.pc = rn_is_in.pc;
          alu_transaction.pc_next = rn_is_in.pc_next;
        end
        {sll, base_f7}: begin   //SLL

          alu_transaction.valid           = 1'b1;
          alu_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            alu_transaction.rs1_ready = 1'b1;
          end
          alu_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            alu_transaction.rs2_ready = 1'b1;
          end
          alu_transaction.paddr1          = rn_is_in.paddr1;
          alu_transaction.paddr2_exists   = 1'b1;
          alu_transaction.paddr2          = rn_is_in.paddr2;

          alu_transaction.alu_operation = alu_sll;
          alu_transaction.pdest         = rn_is_in.pdest;
          alu_transaction.rd_addr       = rn_is_in.rd;
          alu_transaction.is_alu_imm    = 1'b0;
          alu_transaction.alu_t_imm     = '0;
          alu_transaction.is_auipc      = 1'b0;
          alu_transaction.is_lui        = 1'b0;
          alu_transaction.rob_index     = rn_is_in.rob_index;
          // alu_transaction.pc            = '0;

          alu_transaction.order = rn_is_in.order;
          alu_transaction.instr = rn_is_in.instr;
          alu_transaction.rs1_addr = rn_is_in.rs1;
          alu_transaction.rs2_addr = rn_is_in.rs2;
          alu_transaction.pc = rn_is_in.pc;
          alu_transaction.pc_next = rn_is_in.pc_next;
        end
        {sr, base_f7}: begin   //SRL

          alu_transaction.valid           = 1'b1;
          alu_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            alu_transaction.rs1_ready = 1'b1;
          end
          alu_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            alu_transaction.rs2_ready = 1'b1;
          end
          alu_transaction.paddr1          = rn_is_in.paddr1;
          alu_transaction.paddr2_exists   = 1'b1;
          alu_transaction.paddr2          = rn_is_in.paddr2;

          alu_transaction.alu_operation = alu_srl;
          alu_transaction.pdest         = rn_is_in.pdest;
          alu_transaction.rd_addr       = rn_is_in.rd;
          alu_transaction.is_alu_imm    = 1'b0;
          alu_transaction.alu_t_imm     = '0;
          alu_transaction.is_auipc      = 1'b0;
          alu_transaction.is_lui        = 1'b0;
          alu_transaction.rob_index     = rn_is_in.rob_index;
          // alu_transaction.pc            = '0;

          alu_transaction.order = rn_is_in.order;
          alu_transaction.instr = rn_is_in.instr;
          alu_transaction.rs1_addr = rn_is_in.rs1;
          alu_transaction.rs2_addr = rn_is_in.rs2;
          alu_transaction.pc = rn_is_in.pc;
         alu_transaction.pc_next = rn_is_in.pc_next;
        end
        {sr, sub_sra_f7}: begin   //SRA

          alu_transaction.valid           = 1'b1;
          alu_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            alu_transaction.rs1_ready = 1'b1;
          end
          alu_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            alu_transaction.rs2_ready = 1'b1;
          end
          alu_transaction.paddr1          = rn_is_in.paddr1;
          alu_transaction.paddr2_exists   = 1'b1;
          alu_transaction.paddr2          = rn_is_in.paddr2;

          alu_transaction.alu_operation = alu_sra;
          alu_transaction.pdest         = rn_is_in.pdest;
          alu_transaction.rd_addr       = rn_is_in.rd;
          alu_transaction.is_alu_imm    = 1'b0;
          alu_transaction.alu_t_imm     = '0;
          alu_transaction.is_auipc      = 1'b0;
          alu_transaction.is_lui        = 1'b0;
          alu_transaction.rob_index     = rn_is_in.rob_index;
          // alu_transaction.pc            = '0;

          alu_transaction.order = rn_is_in.order;
          alu_transaction.instr = rn_is_in.instr;
          alu_transaction.rs1_addr = rn_is_in.rs1;
          alu_transaction.rs2_addr = rn_is_in.rs2;
          alu_transaction.pc = rn_is_in.pc;
          alu_transaction.pc_next = rn_is_in.pc_next;
        end
        {axor, base_f7}: begin   //XOR

          alu_transaction.valid           = 1'b1;
          alu_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            alu_transaction.rs1_ready = 1'b1;
          end
          alu_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            alu_transaction.rs2_ready = 1'b1;
          end
          alu_transaction.paddr1          = rn_is_in.paddr1;
          alu_transaction.paddr2_exists   = 1'b1;
          alu_transaction.paddr2          = rn_is_in.paddr2;

          alu_transaction.alu_operation = alu_xor;
          alu_transaction.pdest         = rn_is_in.pdest;
          alu_transaction.rd_addr       = rn_is_in.rd;
          alu_transaction.is_alu_imm    = 1'b0;
          alu_transaction.alu_t_imm     = '0;
          alu_transaction.is_auipc      = 1'b0;
          alu_transaction.is_lui        = 1'b0;
          alu_transaction.rob_index     = rn_is_in.rob_index;
          // alu_transaction.pc            = '0;

          alu_transaction.order = rn_is_in.order;
          alu_transaction.instr = rn_is_in.instr;
          alu_transaction.rs1_addr = rn_is_in.rs1;
          alu_transaction.rs2_addr = rn_is_in.rs2;
          alu_transaction.pc = rn_is_in.pc;
          alu_transaction.pc_next = rn_is_in.pc_next;
        end
        {aor, base_f7}: begin   //OR

          alu_transaction.valid           = 1'b1;
          alu_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            alu_transaction.rs1_ready = 1'b1;
          end
          alu_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            alu_transaction.rs2_ready = 1'b1;
          end
          alu_transaction.paddr1          = rn_is_in.paddr1;
          alu_transaction.paddr2_exists   = 1'b1;
          alu_transaction.paddr2          = rn_is_in.paddr2;

          alu_transaction.alu_operation = alu_or;
          alu_transaction.pdest         = rn_is_in.pdest;
          alu_transaction.rd_addr       = rn_is_in.rd;
          alu_transaction.is_alu_imm    = 1'b0;
          alu_transaction.alu_t_imm     = '0;
          alu_transaction.is_auipc      = 1'b0;
          alu_transaction.is_lui        = 1'b0;
          alu_transaction.rob_index     = rn_is_in.rob_index;
          // alu_transaction.pc            = '0;

          alu_transaction.order = rn_is_in.order;
          alu_transaction.instr = rn_is_in.instr;
          alu_transaction.rs1_addr = rn_is_in.rs1;
          alu_transaction.rs2_addr = rn_is_in.rs2;
          alu_transaction.pc = rn_is_in.pc;
          alu_transaction.pc_next = rn_is_in.pc_next;
        end
        {aand, base_f7}: begin   //AND

          alu_transaction.valid           = 1'b1;
          alu_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            alu_transaction.rs1_ready = 1'b1;
          end
          alu_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            alu_transaction.rs2_ready = 1'b1;
          end
          alu_transaction.paddr1          = rn_is_in.paddr1;
          alu_transaction.paddr2_exists   = 1'b1;
          alu_transaction.paddr2          = rn_is_in.paddr2;

          alu_transaction.alu_operation = alu_and;
          alu_transaction.pdest         = rn_is_in.pdest;
          alu_transaction.rd_addr       = rn_is_in.rd;
          alu_transaction.is_alu_imm    = 1'b0;
          alu_transaction.alu_t_imm     = '0;
          alu_transaction.is_auipc      = 1'b0;
          alu_transaction.is_lui        = 1'b0;
          alu_transaction.rob_index     = rn_is_in.rob_index;
          // alu_transaction.pc            = '0;

          alu_transaction.order = rn_is_in.order;
          alu_transaction.instr = rn_is_in.instr;
          alu_transaction.rs1_addr = rn_is_in.rs1;
          alu_transaction.rs2_addr = rn_is_in.rs2;
          alu_transaction.pc = rn_is_in.pc;
          alu_transaction.pc_next = rn_is_in.pc_next;
        end
        {slt, base_f7}: begin   //SLT

          br_cmp_transaction.valid           = 1'b1;
          br_cmp_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            br_cmp_transaction.rs1_ready = 1'b1;
          end
          br_cmp_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            br_cmp_transaction.rs2_ready = 1'b1;
          end
          br_cmp_transaction.paddr1          = rn_is_in.paddr1;
          br_cmp_transaction.paddr2_exists   = 1'b1;
          br_cmp_transaction.paddr2          = rn_is_in.paddr2;

          br_cmp_transaction.is_branch        = 1'b0; //cmp
          br_cmp_transaction.slt_type         = slt_oper;
          br_cmp_transaction.cmp_operation    = blt;
          br_cmp_transaction.paddr1           = rn_is_in.paddr1;
          br_cmp_transaction.paddr2           = rn_is_in.paddr2;
          br_cmp_transaction.br_cmp_imm[11:0] = '0;
          br_cmp_transaction.pdest            = rn_is_in.pdest;
          br_cmp_transaction.rob_index        = rn_is_in.rob_index;
          br_cmp_transaction.rd_addr          = rn_is_in.rd;

          br_cmp_transaction.order = rn_is_in.order;
          br_cmp_transaction.instr = rn_is_in.instr;
          br_cmp_transaction.rs1_addr = rn_is_in.rs1;
          br_cmp_transaction.rs2_addr = rn_is_in.rs2;
          br_cmp_transaction.pc = rn_is_in.pc;
          br_cmp_transaction.pc_next = rn_is_in.pc_next;
        end
        {sltu, base_f7}: begin   //SLTU

          br_cmp_transaction.valid           = 1'b1;
          br_cmp_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            br_cmp_transaction.rs1_ready = 1'b1;
          end
          br_cmp_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            br_cmp_transaction.rs2_ready = 1'b1;
          end
          br_cmp_transaction.paddr1          = rn_is_in.paddr1;
          br_cmp_transaction.paddr2_exists   = 1'b1;
          br_cmp_transaction.paddr2          = rn_is_in.paddr2;

          br_cmp_transaction.is_branch        = 1'b0; //cmp
          br_cmp_transaction.slt_type         = sltu_oper;
          br_cmp_transaction.cmp_operation    = bltu;
          br_cmp_transaction.paddr1           = rn_is_in.paddr1;
          br_cmp_transaction.paddr2           = rn_is_in.paddr2;
          br_cmp_transaction.br_cmp_imm[11:0] = '0;
          br_cmp_transaction.pdest            = rn_is_in.pdest;
          br_cmp_transaction.rob_index        = rn_is_in.rob_index;
          br_cmp_transaction.rd_addr          = rn_is_in.rd;

          br_cmp_transaction.order = rn_is_in.order;
          br_cmp_transaction.instr = rn_is_in.instr;
          br_cmp_transaction.rs1_addr = rn_is_in.rs1;
          br_cmp_transaction.rs2_addr = rn_is_in.rs2;
          br_cmp_transaction.pc = rn_is_in.pc;
          br_cmp_transaction.pc_next = rn_is_in.pc_next;
        end
        //MUL and DIV
        {mul, mul_div_f7}: begin   //MUL

          mul_transaction.valid           = 1'b1;
          mul_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            mul_transaction.rs1_ready = 1'b1;
          end
          mul_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            mul_transaction.rs2_ready = 1'b1;
          end
          mul_transaction.paddr1          = rn_is_in.paddr1;
          mul_transaction.paddr2_exists   = 1'b1;
          mul_transaction.paddr2          = rn_is_in.paddr2;

          mul_transaction.mul_operation = sig_sig_lo;
          mul_transaction.pdest         = rn_is_in.pdest;
          mul_transaction.rob_index     = rn_is_in.rob_index;
          mul_transaction.rd_addr       = rn_is_in.rd;

          mul_transaction.order = rn_is_in.order;
          mul_transaction.instr = rn_is_in.instr;
          mul_transaction.rs1_addr = rn_is_in.rs1;
          mul_transaction.rs2_addr = rn_is_in.rs2;
          mul_transaction.pc = rn_is_in.pc;
          mul_transaction.pc_next = rn_is_in.pc_next;
        end
        {mulh, mul_div_f7}: begin   //MULH

          mul_transaction.valid           = 1'b1;
          mul_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            mul_transaction.rs1_ready = 1'b1;
          end
          mul_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            mul_transaction.rs2_ready = 1'b1;
          end
          mul_transaction.paddr1          = rn_is_in.paddr1;
          mul_transaction.paddr2_exists   = 1'b1;
          mul_transaction.paddr2          = rn_is_in.paddr2;

          mul_transaction.mul_operation = sig_sig_hi;
          mul_transaction.pdest         = rn_is_in.pdest;
          mul_transaction.rob_index     = rn_is_in.rob_index;
          mul_transaction.rd_addr       = rn_is_in.rd;

          mul_transaction.order = rn_is_in.order;
          mul_transaction.instr = rn_is_in.instr;
          mul_transaction.rs1_addr = rn_is_in.rs1;
          mul_transaction.rs2_addr = rn_is_in.rs2;
          mul_transaction.pc = rn_is_in.pc;
          mul_transaction.pc_next = rn_is_in.pc_next;
        end
        {mulhsu, mul_div_f7}: begin   //MULHSU

          mul_transaction.valid           = 1'b1;
          mul_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            mul_transaction.rs1_ready = 1'b1;
          end
          mul_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            mul_transaction.rs2_ready = 1'b1;
          end
          mul_transaction.paddr1          = rn_is_in.paddr1;
          mul_transaction.paddr2_exists   = 1'b1;
          mul_transaction.paddr2          = rn_is_in.paddr2;

          mul_transaction.mul_operation = sig_uns_hi;
          mul_transaction.pdest         = rn_is_in.pdest;
          mul_transaction.rob_index     = rn_is_in.rob_index;
          mul_transaction.rd_addr       = rn_is_in.rd;

          mul_transaction.order = rn_is_in.order;
          mul_transaction.instr = rn_is_in.instr;
          mul_transaction.rs1_addr = rn_is_in.rs1;
          mul_transaction.rs2_addr = rn_is_in.rs2;
          mul_transaction.pc = rn_is_in.pc;
          mul_transaction.pc_next = rn_is_in.pc_next;
        end
        {mulhu, mul_div_f7}: begin   //MULHU

          mul_transaction.valid           = 1'b1;
          mul_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            mul_transaction.rs1_ready = 1'b1;
          end
          mul_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            mul_transaction.rs2_ready = 1'b1;
          end
          mul_transaction.paddr1          = rn_is_in.paddr1;
          mul_transaction.paddr2_exists   = 1'b1;
          mul_transaction.paddr2          = rn_is_in.paddr2;

          mul_transaction.mul_operation = uns_uns_hi;
          mul_transaction.pdest         = rn_is_in.pdest;
          mul_transaction.rob_index     = rn_is_in.rob_index;
          mul_transaction.rd_addr       = rn_is_in.rd;

          mul_transaction.order = rn_is_in.order;
          mul_transaction.instr = rn_is_in.instr;
          mul_transaction.rs1_addr = rn_is_in.rs1;
          mul_transaction.rs2_addr = rn_is_in.rs2;
          mul_transaction.pc = rn_is_in.pc;
          mul_transaction.pc_next = rn_is_in.pc_next;
        end
        {div, mul_div_f7}: begin   //DIV

          div_transaction.valid           = 1'b1;
          div_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            div_transaction.rs1_ready = 1'b1;
          end
          div_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            div_transaction.rs2_ready = 1'b1;
          end
          div_transaction.paddr1          = rn_is_in.paddr1;
          div_transaction.paddr2_exists   = 1'b1;
          div_transaction.paddr2          = rn_is_in.paddr2;

          div_transaction.div_operation = sig_div;
          div_transaction.pdest         = rn_is_in.pdest;
          div_transaction.rob_index     = rn_is_in.rob_index;
          div_transaction.rd_addr       = rn_is_in.rd;

          div_transaction.order = rn_is_in.order;
          div_transaction.instr = rn_is_in.instr;
          div_transaction.rs1_addr = rn_is_in.rs1;
          div_transaction.rs2_addr = rn_is_in.rs2;
          div_transaction.pc = rn_is_in.pc;
          div_transaction.pc_next = rn_is_in.pc_next;
        end
        {divu, mul_div_f7}: begin   //DIVU

          div_transaction.valid           = 1'b1;
          div_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            div_transaction.rs1_ready = 1'b1;
          end
          div_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            div_transaction.rs2_ready = 1'b1;
          end
          div_transaction.paddr1          = rn_is_in.paddr1;
          div_transaction.paddr2_exists   = 1'b1;
          div_transaction.paddr2          = rn_is_in.paddr2;

          div_transaction.div_operation = uns_div;
          div_transaction.pdest         = rn_is_in.pdest;
          div_transaction.rob_index     = rn_is_in.rob_index;
          div_transaction.rd_addr       = rn_is_in.rd;

          div_transaction.order = rn_is_in.order;
          div_transaction.instr = rn_is_in.instr;
          div_transaction.rs1_addr = rn_is_in.rs1;
          div_transaction.rs2_addr = rn_is_in.rs2;
          div_transaction.pc = rn_is_in.pc;
          div_transaction.pc_next = rn_is_in.pc_next;
        end
        {rem, mul_div_f7}: begin   //REM

          div_transaction.valid           = 1'b1;
          div_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            div_transaction.rs1_ready = 1'b1;
          end
          div_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            div_transaction.rs2_ready = 1'b1;
          end
          div_transaction.paddr1          = rn_is_in.paddr1;
          div_transaction.paddr2_exists   = 1'b1;
          div_transaction.paddr2          = rn_is_in.paddr2;

          div_transaction.div_operation = sig_rem;
          div_transaction.pdest         = rn_is_in.pdest;
          div_transaction.rob_index     = rn_is_in.rob_index;
          div_transaction.rd_addr       = rn_is_in.rd;

          div_transaction.order = rn_is_in.order;
          div_transaction.instr = rn_is_in.instr;
          div_transaction.rs1_addr = rn_is_in.rs1;
          div_transaction.rs2_addr = rn_is_in.rs2;
          div_transaction.pc = rn_is_in.pc;
          div_transaction.pc_next = rn_is_in.pc_next;
        end
        {remu, mul_div_f7}: begin   //REMU

          div_transaction.valid           = 1'b1;
          div_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            div_transaction.rs1_ready = 1'b1;
          end
          div_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            div_transaction.rs2_ready = 1'b1;
          end
          div_transaction.paddr1          = rn_is_in.paddr1;
          div_transaction.paddr2_exists   = 1'b1;
          div_transaction.paddr2          = rn_is_in.paddr2;

          div_transaction.div_operation = uns_rem;
          div_transaction.pdest         = rn_is_in.pdest;
          div_transaction.rob_index     = rn_is_in.rob_index;
          div_transaction.rd_addr       = rn_is_in.rd;

          div_transaction.order = rn_is_in.order;
          div_transaction.instr = rn_is_in.instr;
          div_transaction.rs1_addr = rn_is_in.rs1;
          div_transaction.rs2_addr = rn_is_in.rs2;
          div_transaction.pc = rn_is_in.pc;
          div_transaction.pc_next = rn_is_in.pc_next;
        end
        default: begin    //INVALID
          alu_transaction.valid    = 1'b0;
          mul_transaction.valid    = 1'b0;
          div_transaction.valid    = 1'b0;
          br_cmp_transaction.valid = 1'b0;
        end
      endcase
    end
    else if(store_operation) begin
      mem_transaction.valid            = 1'b1;
      mem_transaction.mem_base_paddr1  = rn_is_in.paddr1;

      mem_transaction.rs1_ready        = rn_is_in.paddr1_ready;
      if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
        mem_transaction.rs1_ready      = 1'b1;
      end
      
      mem_transaction.mem_src_paddr2   = rn_is_in.paddr2;
      mem_transaction.paddr2_exists    = 1'b1;

      mem_transaction.rs2_ready        = rn_is_in.paddr2_ready;
      if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
        mem_transaction.rs2_ready      = 1'b1;
      end

      mem_transaction.pdest    = rn_is_in.pdest;
      mem_transaction.rd_addr  = rn_is_in.rd;

      mem_transaction.order    = rn_is_in.order;
      mem_transaction.instr    = rn_is_in.instr;
      mem_transaction.rs1_addr = rn_is_in.rs1;
      mem_transaction.rs2_addr = rn_is_in.rs2;
      mem_transaction.pc       = rn_is_in.pc;
      mem_transaction.pc_next  = rn_is_in.pc_next;

      instruction_to_push.word = rn_is_in.instr;
      mem_transaction.mem_rmask = '0;

      mem_transaction.mem_funct3 = instruction_to_push.s_type.funct3;
      mem_transaction.mem_imm[11:5] = instruction_to_push.s_type.imm_s_top;
      mem_transaction.mem_imm[4:0]  = instruction_to_push.s_type.imm_s_bot;

      mem_transaction.rob_index = rn_is_in.rob_index;

      mem_transaction.is_store = 1'b1;
    end
    else if(load_operation) begin
      mem_transaction.valid            = 1'b1;
      mem_transaction.mem_base_paddr1  = rn_is_in.paddr1;

      mem_transaction.rs1_ready        = rn_is_in.paddr1_ready;
      if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
        mem_transaction.rs1_ready      = 1'b1;
      end
      
      mem_transaction.paddr2_exists    = 1'b0;

      mem_transaction.pdest    = rn_is_in.pdest;
      mem_transaction.rd_addr  = rn_is_in.rd;

      mem_transaction.order    = rn_is_in.order;
      mem_transaction.instr    = rn_is_in.instr;
      mem_transaction.rs1_addr = rn_is_in.rs1;
      mem_transaction.rs2_addr = rn_is_in.rs2;
      mem_transaction.pc       = rn_is_in.pc;
      mem_transaction.pc_next  = rn_is_in.pc_next;

      instruction_to_push.word = rn_is_in.instr;
      mem_transaction.mem_wmask = '0;

      mem_transaction.mem_funct3    = instruction_to_push.i_type.funct3;
      mem_transaction.mem_imm[11:0] = instruction_to_push.i_type.i_imm;

      mem_transaction.rob_index = rn_is_in.rob_index;

      mem_transaction.is_store = 1'b0;
    end
    else if(jal_operation) begin
      br_cmp_transaction.valid           = 1'b1;
      br_cmp_transaction.rs1_ready       = 1'b1;
      br_cmp_transaction.rs2_ready       = 1'b1;
      br_cmp_transaction.paddr2_exists   = 1'b0;

      br_cmp_transaction.is_branch        = 1'b0; //cmp
      br_cmp_transaction.is_jal           = 1'b1;
      br_cmp_transaction.jal_imm[20:0] = rn_is_in.imm[20:0];
      br_cmp_transaction.pdest            = rn_is_in.pdest;
      br_cmp_transaction.rob_index        = rn_is_in.rob_index;
      br_cmp_transaction.rd_addr          = rn_is_in.rd;

      br_cmp_transaction.order = rn_is_in.order;
      br_cmp_transaction.instr = rn_is_in.instr;
      br_cmp_transaction.pc = rn_is_in.pc;
      br_cmp_transaction.pc_next = rn_is_in.pc_next;
    end
    else if(jalr_operation) begin
      br_cmp_transaction.valid           = 1'b1;
      br_cmp_transaction.rs1_ready       = rn_is_in.paddr1_ready;
      if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
        br_cmp_transaction.rs1_ready = 1'b1;
      end
      br_cmp_transaction.rs2_ready       = 1'b1;

      br_cmp_transaction.paddr1          = rn_is_in.paddr1;
      br_cmp_transaction.paddr2_exists   = 1'b0;

      br_cmp_transaction.is_branch        = 1'b0; //cmp
      br_cmp_transaction.is_jalr          = 1'b1;
      br_cmp_transaction.paddr1           = rn_is_in.paddr1;
      br_cmp_transaction.br_cmp_imm[11:0] = rn_is_in.imm[11:0];
      br_cmp_transaction.pdest            = rn_is_in.pdest;
      br_cmp_transaction.rob_index        = rn_is_in.rob_index;
      br_cmp_transaction.rd_addr          = rn_is_in.rd;

      br_cmp_transaction.order = rn_is_in.order;
      br_cmp_transaction.instr = rn_is_in.instr;
      br_cmp_transaction.rs1_addr = rn_is_in.rs1;
      br_cmp_transaction.pc = rn_is_in.pc;
      br_cmp_transaction.pc_next = rn_is_in.pc_next;
    end
    else if(br_operation) begin   // Branch operation
      unique case(rn_is_in.funct3)
        beq: begin
          br_cmp_transaction.valid           = 1'b1;
          br_cmp_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            br_cmp_transaction.rs1_ready = 1'b1;
          end
          br_cmp_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            br_cmp_transaction.rs2_ready = 1'b1;
          end
          br_cmp_transaction.paddr1          = rn_is_in.paddr1;
          br_cmp_transaction.paddr2_exists   = 1'b1;
          br_cmp_transaction.paddr2          = rn_is_in.paddr2;

          br_cmp_transaction.is_branch        = 1'b1; //cmp
          br_cmp_transaction.cmp_operation    = beq;
          br_cmp_transaction.paddr1           = rn_is_in.paddr1;
          br_cmp_transaction.paddr2           = rn_is_in.paddr2;
          br_cmp_transaction.br_cmp_imm[11:0] = '0;
          br_cmp_transaction.br_offset[31:0] = rn_is_in.imm[31:0];
          br_cmp_transaction.pdest            = rn_is_in.pdest;
          br_cmp_transaction.rob_index        = rn_is_in.rob_index;
          br_cmp_transaction.rd_addr          = rn_is_in.rd;

          br_cmp_transaction.order = rn_is_in.order;
          br_cmp_transaction.instr = rn_is_in.instr;
          br_cmp_transaction.rs1_addr = rn_is_in.rs1;
          br_cmp_transaction.rs2_addr = rn_is_in.rs2;
          br_cmp_transaction.pc = rn_is_in.pc;
          br_cmp_transaction.pc_next = rn_is_in.pc_next;
        end
        bne: begin
          br_cmp_transaction.valid           = 1'b1;
          br_cmp_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            br_cmp_transaction.rs1_ready = 1'b1;
          end
          br_cmp_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            br_cmp_transaction.rs2_ready = 1'b1;
          end
          br_cmp_transaction.paddr1          = rn_is_in.paddr1;
          br_cmp_transaction.paddr2_exists   = 1'b1;
          br_cmp_transaction.paddr2          = rn_is_in.paddr2;

          br_cmp_transaction.is_branch        = 1'b1; //cmp
          br_cmp_transaction.cmp_operation    = bne;
          br_cmp_transaction.paddr1           = rn_is_in.paddr1;
          br_cmp_transaction.paddr2           = rn_is_in.paddr2;
          br_cmp_transaction.br_cmp_imm[11:0] = '0;
          br_cmp_transaction.br_offset[31:0] = rn_is_in.imm[31:0];
          br_cmp_transaction.pdest            = rn_is_in.pdest;
          br_cmp_transaction.rob_index        = rn_is_in.rob_index;
          br_cmp_transaction.rd_addr          = rn_is_in.rd;

          br_cmp_transaction.order = rn_is_in.order;
          br_cmp_transaction.instr = rn_is_in.instr;
          br_cmp_transaction.rs1_addr = rn_is_in.rs1;
          br_cmp_transaction.rs2_addr = rn_is_in.rs2;
          br_cmp_transaction.pc = rn_is_in.pc;
          br_cmp_transaction.pc_next = rn_is_in.pc_next;
        end
        blt: begin
          br_cmp_transaction.valid           = 1'b1;
          br_cmp_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            br_cmp_transaction.rs1_ready = 1'b1;
          end
          br_cmp_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            br_cmp_transaction.rs2_ready = 1'b1;
          end
          br_cmp_transaction.paddr1          = rn_is_in.paddr1;
          br_cmp_transaction.paddr2_exists   = 1'b1;
          br_cmp_transaction.paddr2          = rn_is_in.paddr2;

          br_cmp_transaction.is_branch        = 1'b1; //cmp
          br_cmp_transaction.cmp_operation    = blt;
          br_cmp_transaction.paddr1           = rn_is_in.paddr1;
          br_cmp_transaction.paddr2           = rn_is_in.paddr2;
          br_cmp_transaction.br_cmp_imm[11:0] = '0;
          br_cmp_transaction.br_offset[31:0] = rn_is_in.imm[31:0];
          br_cmp_transaction.pdest            = rn_is_in.pdest;
          br_cmp_transaction.rob_index        = rn_is_in.rob_index;
          br_cmp_transaction.rd_addr          = rn_is_in.rd;

          br_cmp_transaction.order = rn_is_in.order;
          br_cmp_transaction.instr = rn_is_in.instr;
          br_cmp_transaction.rs1_addr = rn_is_in.rs1;
          br_cmp_transaction.rs2_addr = rn_is_in.rs2;
          br_cmp_transaction.pc = rn_is_in.pc;
          br_cmp_transaction.pc_next = rn_is_in.pc_next;
        end
        bge: begin
          br_cmp_transaction.valid           = 1'b1;
          br_cmp_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            br_cmp_transaction.rs1_ready = 1'b1;
          end
          br_cmp_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            br_cmp_transaction.rs2_ready = 1'b1;
          end
          br_cmp_transaction.paddr1          = rn_is_in.paddr1;
          br_cmp_transaction.paddr2_exists   = 1'b1;
          br_cmp_transaction.paddr2          = rn_is_in.paddr2;

          br_cmp_transaction.is_branch        = 1'b1; //cmp
          br_cmp_transaction.cmp_operation    = bge;
          br_cmp_transaction.paddr1           = rn_is_in.paddr1;
          br_cmp_transaction.paddr2           = rn_is_in.paddr2;
          br_cmp_transaction.br_cmp_imm[11:0] = '0;
          br_cmp_transaction.br_offset[31:0] = rn_is_in.imm[31:0];
          br_cmp_transaction.pdest            = rn_is_in.pdest;
          br_cmp_transaction.rob_index        = rn_is_in.rob_index;
          br_cmp_transaction.rd_addr          = rn_is_in.rd;

          br_cmp_transaction.order = rn_is_in.order;
          br_cmp_transaction.instr = rn_is_in.instr;
          br_cmp_transaction.rs1_addr = rn_is_in.rs1;
          br_cmp_transaction.rs2_addr = rn_is_in.rs2;
          br_cmp_transaction.pc = rn_is_in.pc;
          br_cmp_transaction.pc_next = rn_is_in.pc_next;
        end
        bltu: begin
          br_cmp_transaction.valid           = 1'b1;
          br_cmp_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            br_cmp_transaction.rs1_ready = 1'b1;
          end
          br_cmp_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            br_cmp_transaction.rs2_ready = 1'b1;
          end
          br_cmp_transaction.paddr1          = rn_is_in.paddr1;
          br_cmp_transaction.paddr2_exists   = 1'b1;
          br_cmp_transaction.paddr2          = rn_is_in.paddr2;

          br_cmp_transaction.is_branch        = 1'b1; //cmp
          br_cmp_transaction.cmp_operation    = bltu;
          br_cmp_transaction.paddr1           = rn_is_in.paddr1;
          br_cmp_transaction.paddr2           = rn_is_in.paddr2;
          br_cmp_transaction.br_cmp_imm[11:0] = '0;
          br_cmp_transaction.br_offset[31:0] = rn_is_in.imm[31:0];
          br_cmp_transaction.pdest            = rn_is_in.pdest;
          br_cmp_transaction.rob_index        = rn_is_in.rob_index;
          br_cmp_transaction.rd_addr          = rn_is_in.rd;

          br_cmp_transaction.order = rn_is_in.order;
          br_cmp_transaction.instr = rn_is_in.instr;
          br_cmp_transaction.rs1_addr = rn_is_in.rs1;
          br_cmp_transaction.rs2_addr = rn_is_in.rs2;
          br_cmp_transaction.pc = rn_is_in.pc;
          br_cmp_transaction.pc_next = rn_is_in.pc_next;
        end
        bgeu: begin
          br_cmp_transaction.valid           = 1'b1;
          br_cmp_transaction.rs1_ready       = rn_is_in.paddr1_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr1) begin
            br_cmp_transaction.rs1_ready = 1'b1;
          end
          br_cmp_transaction.rs2_ready       = rn_is_in.paddr2_ready;
          if(wb_rd_status && wb_rd_paddr == rn_is_in.paddr2) begin
            br_cmp_transaction.rs2_ready = 1'b1;
          end
          br_cmp_transaction.paddr1          = rn_is_in.paddr1;
          br_cmp_transaction.paddr2_exists   = 1'b1;
          br_cmp_transaction.paddr2          = rn_is_in.paddr2;

          br_cmp_transaction.is_branch        = 1'b1; //cmp
          br_cmp_transaction.cmp_operation    = bgeu;
          br_cmp_transaction.paddr1           = rn_is_in.paddr1;
          br_cmp_transaction.paddr2           = rn_is_in.paddr2;
          br_cmp_transaction.br_cmp_imm[11:0] = '0;
          br_cmp_transaction.br_offset[31:0] = rn_is_in.imm[31:0];
          br_cmp_transaction.pdest            = rn_is_in.pdest;
          br_cmp_transaction.rob_index        = rn_is_in.rob_index;
          br_cmp_transaction.rd_addr          = rn_is_in.rd;

          br_cmp_transaction.order = rn_is_in.order;
          br_cmp_transaction.instr = rn_is_in.instr;
          br_cmp_transaction.rs1_addr = rn_is_in.rs1;
          br_cmp_transaction.rs2_addr = rn_is_in.rs2;
          br_cmp_transaction.pc = rn_is_in.pc;
          br_cmp_transaction.pc_next = rn_is_in.pc_next;
        end
        default: begin
          br_cmp_transaction = '0;
        end
      endcase
    end
    alu1_rsqueue_wdata = alu_transaction;
    mul1_rsqueue_wdata = mul_transaction;
    div1_rsqueue_wdata = div_transaction;
    br1_rsqueue_wdata  = br_cmp_transaction;
    mem1_rsqueue_wdata = mem_transaction;

    alu1_rsqueue_we = alu_transaction.valid    && !alu1_rsqueue_full;
    mul1_rsqueue_we = mul_transaction.valid    && !mul1_rsqueue_full;
    div1_rsqueue_we = div_transaction.valid    && !div1_rsqueue_full;
    br1_rsqueue_we  = br_cmp_transaction.valid && !br1_rsqueue_full;
    mem1_rsqueue_we = mem_transaction.valid    && !mem1_rsqueue_full;
    
    //br1_rsqueue_we     = '0;

  end

endmodule : issue

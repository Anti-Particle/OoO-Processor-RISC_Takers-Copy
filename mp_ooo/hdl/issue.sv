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

  output logic     issue_stall
  
);

  assign issue_stall = alu1_rsqueue_full | mul1_rsqueue_full | div1_rsqueue_full | br1_rsqueue_full;

  //assign alu1_rsqueue_we = '0;  // To avoid warning
  //assign alu1_rsqueue_wdata = '0; // To avoid warning

  //assign mul1_rsqueue_we = '0;  // To avoid warning
  //assign mul1_rsqueue_wdata = '0; // To avoid warning

  //assign div1_rsqueue_we = '0;  // To avoid warning
  //assign div1_rsqueue_wdata = '0; // To avoid warning

  //assign br1_rsqueue_we = '0;  // To avoid warning
  //assign br1_rsqueue_wdata = '0; // To avoid warning

  logic  reg_operation;
  logic  imm_operation;
  logic  arithmetic_operation;
  logic  regular_alu_operation;
  logic  sub_sra_operation;
  logic  mult_div_operation;
  
  assign reg_operation         = rn_is_in.opcode == op_reg;
  assign imm_operation         = rn_is_in.opcode == op_imm;
  assign arithmetic_operation  = reg_operation || imm_operation;
  assign regular_alu_operation = rn_is_in.funct7 == base_f7;
  assign sub_sra_operation     = rn_is_in.funct7 == sub_sra_f7;
  assign mult_div_operation    = rn_is_in.funct7 == mul_div_f7;

  
  rn_is_t temp; // To avoid warning
  assign temp = rn_is_in;  // To avoid warning

  alu_transaction_t alu_transaction;

  
  always_comb begin
    alu1_rsqueue_we    = '0;
    alu1_rsqueue_wdata = '0;
    mul1_rsqueue_we    = '0;
    mul1_rsqueue_wdata = '0;
    div1_rsqueue_we    = '0;
    div1_rsqueue_wdata = '0;
    br1_rsqueue_we     = '0;
    br1_rsqueue_wdata  = '0;

    alu_transaction = '0;


    if(imm_operation) begin
      unique case({rn_is_in.funct3, rn_is_in.funct7})
        {add, base_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_add;
        end
        {sll, base_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_sll;
        end
        {sr, base_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_srl;
        end
        {sr, sub_sra_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_sra;
        end
        {axor, base_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_xor;
        end
        {aor, base_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_or;
        end
        {aand, base_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_or;
        end
        {slt, base_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_or; //cmp
        end
        {sltu, base_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_or; //also cmp
        end
        default: begin
          alu_transaction.valid = 1'b0;
        end
      endcase
    end

    /*
    typedef struct packed {
      logic        valid;
      alu_ops      alu_operation;
      logic [5:0]  paddr1;
      logic [5:0]  paddr2;
      logic [5:0]  pdest;
      logic        is_alu_imm;
      logic [11:0] alu_t_imm;
    } alu_transaction_t;

    typedef enum logic [2:0] {
      add  = 3'b000, //check logic 30 for sub if op_reg opcode (funct7)
      sll  = 3'b001,
      slt  = 3'b010,
      sltu = 3'b011,
      axor = 3'b100,
      sr   = 3'b101, //check logic 30 for logical/arithmetic (funct7)
      aor  = 3'b110,
      aand = 3'b111
    } arith_funct3_t;

    typedef enum logic [6:0] {
      base_f7    = 7'b0000000,
      sub_sra_f7 = 7'b0100000,
      mul_div_f7 = 7'b0000001  // check funct3 for mul/div specifics
    } arith_funct7_t;
    */
    else if(reg_operation) begin
      unique case({rn_is_in.funct3, rn_is_in.funct7})
        {add, base_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_add;
        end
        {add, sub_sra_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_sub;
        end
        {sll, base_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_sll;
        end
        {sr, base_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_srl;
        end
        {sr, sub_sra_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_sra;
        end
        {axor, base_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_xor;
        end
        {aor, base_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_or;
        end
        {aand, base_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_or;
        end
        {slt, base_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_sll; //cmp
        end
        {sltu, base_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_sll;//also cmp
        end
        //MUL and DIV
        {mul, mul_div_f7}: begin
          alu_transaction.valid = 1'b1;
          alu_transaction.alu_operation = alu_sll;//also cmp
        end
        default: begin
          alu_transaction.valid = 1'b0;
        end
      endcase
    end


  end

endmodule : issue
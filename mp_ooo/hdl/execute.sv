module execute
import centralized_params::*;
import rv32i_types::*;
(
  input  logic                         clk,
  input  logic                         rst,

  output logic                                    alu1_rsqueue_re,
  output logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] alu1_rsqueue_read_index,
  input  logic [ALU1_RES_Q_WIDTH-1:0]             alu1_rsqueue_rdata,
  input  logic                                    alu1_rsqueue_empty,

  input  logic [1:0]                   alu1_rsqueue_ready_input  [ALU1_RES_Q_DEPTH],
  input  logic                         alu1_rsqueue_valid_inputs [ALU1_RES_Q_DEPTH],
  input  logic                         alu1_writeback_busy;
  output logic [5:0]                   alu1_paddr1;
  output logic [5:0]                   alu1_paddr2;
  input  logic [31:0]                  alu1_pdata1;
  input  logic [31:0]                  alu1_pdata2;

  output logic                         mul1_rsqueue_re,
  input  logic [MUL1_RES_Q_WIDTH-1:0]  mul1_rsqueue_rdata,
  input  logic                         mul1_rsqueue_empty,
  input  logic [1:0]                   mul1_rsqueue_ready_input  [ALU1_RES_Q_DEPTH],
  input  logic                         mul1_rsqueue_valid_inputs [ALU1_RES_Q_DEPTH],
  input  logic                         mul1_writeback_busy;

  output logic                         div1_rsqueue_re,
  input  logic [DIV1_RES_Q_WIDTH-1:0]  div1_rsqueue_rdata,
  input  logic                         div1_rsqueue_empty,
  input  logic [1:0]                   div1_rsqueue_ready_input  [ALU1_RES_Q_DEPTH],
  input  logic                         div1_rsqueue_valid_inputs [ALU1_RES_Q_DEPTH],
  input  logic                         div1_writeback_busy;

  output logic                         br1_rsqueue_re,
  input  logic [BR1_RES_Q_WIDTH-1:0]   br1_rsqueue_rdata,
  input  logic                         br1_rsqueue_empty,
  input  logic [1:0]                   br1_rsqueue_ready_input  [ALU1_RES_Q_DEPTH],
  input  logic                         br1_rsqueue_valid_inputs [ALU1_RES_Q_DEPTH],
  input  logic                         br1_writeback_busy;
);

  logic [31:0] mul1_a, mul1_b;
  logic [63:0] mul1_full_res;
  logic mul1_stall;
  logic mul1_begin;
  logic mul1_finished;

  logic [31:0] div1_a, div1_b;
  logic [31:0] div1_quot, div1_rem;
  logic div1_stall;
  logic div1_begin;
  logic div1_finished;
  logic div1_div0;

  logic [31:0] alu1_a, alu1_b;
  logic [31:0] alu1_out;
  // alu_ops      alu1_op; 
  logic [2:0] alu1_op;

  logic [31:0]    cmp1_a, cmp1_b;
  // logic [31:0]    cmp1_out;
  logic cmp1_out;
  // branch_funct3_t cmp1_op; 
  logic [2:0] cmp1_op;


  logic [ALU1_RES_Q_DEPTH] alu1_rs1_readys;
  logic [ALU1_RES_Q_DEPTH] alu1_rs2_readys;
  logic [ALU1_RES_Q_DEPTH] alu1_valids;

  always_comb begin
    for(integer i = 0; i < ALU1_RES_Q_DEPTH; i++) begin
      alu1_rs1_readys[i] = alu1_rsqueue_ready_input [i][0];
      alu1_rs2_readys[i] = alu1_rsqueue_ready_input [i][1];
      alu1_valids    [i] = alu1_rsqueue_valid_inputs[i];
    end
  end

  assign mul1_a = '0;
  assign mul1_b = '0;
  assign mul1_stall = '0;
  assign mul1_begin = '0;

  assign div1_a = '0;
  assign div1_b = '0;
  assign div1_stall = '0;
  assign div1_begin = '0;

  assign alu1_a  = '0;
  assign alu1_b  = '0;
  assign alu1_op = '0;

  assign cmp1_a  = '0;
  assign cmp1_b  = '0;
  assign cmp1_op = '0;

  DW_mult_seq #(
    .a_width    (MUL1_A_WIDTH),
    .b_width    (MUL1_B_WIDTH),
    .tc_mode    (MUL1_TC_MODE),
    .num_cyc    (MUL1_NUM_CYC),
    .rst_mode   (MUL1_RST_MODE),
    .input_mode (MUL1_INP_MODE),
    .output_mode(MUL1_OUT_MODE),
    .early_start(MUL1_EARLY_START)
  ) multiplier1 (
    .clk      (clk),
    .rst_n    (!rst),
    .hold     (mul1_stall),
    .start    (mul1_begin),
    .a        (mul1_a),
    .b        (mul1_b),
    .complete (mul1_finished),
    .product  (mul1_full_res)
  );

  DW_div_seq #(
    .a_width     (DIV1_A_WIDTH),
    .b_width     (DIV1_B_WIDTH),
    .tc_mode     (DIV1_TC_MODE),
    .num_cyc     (DIV1_NUM_CYC),
    .rst_mode    (DIV1_RST_MODE),
    .input_mode  (DIV1_INP_MODE),
    .output_mode (DIV1_OUT_MODE),
    .early_start (DIV1_EARLY_START)
  ) divider1 (
    .clk         (clk),
    .rst_n       (!rst),
    .hold        (div1_stall),
    .start       (div1_begin),
    .a           (div1_a),
    .b           (div1_b),
    .complete    (div1_finished),
    .divide_by_0 (div1_div0),
    .quotient    (div1_quot),
    .remainder   (div1_rem)
  );

  alu alu1(
    .a      (alu1_a),
    .b      (alu1_b),
    .aluop  (alu1_op),
    .aluout (alu1_out)
  );

  cmp cmp1(
    .a      (cmp1_a),
    .b      (cmp1_b),
    .cmpop  (cmp1_op),
    .cmpout (cmp1_out)
  );


  // To avoid warning
  //

  logic [ALU1_RES_Q_WIDTH-1:0] temp1;
  logic temp2;
  assign temp1 = alu1_rsqueue_rdata;
  assign temp2 = alu1_rsqueue_empty;
  //

  logic [MUL1_RES_Q_WIDTH-1:0] temp3;
  logic temp4;
  assign temp3 = mul1_rsqueue_rdata;
  assign temp4 = mul1_rsqueue_empty;

  logic [DIV1_RES_Q_WIDTH-1:0] temp5;
  logic temp6;
  assign temp5 = div1_rsqueue_rdata;
  assign temp6 = div1_rsqueue_empty;

  logic [BR1_RES_Q_WIDTH-1:0] temp7;
  logic temp8;
  assign temp7 = br1_rsqueue_rdata;
  assign temp8 = br1_rsqueue_empty;

  assign alu1_rsqueue_re = '0;  // To avoid warning
  assign mul1_rsqueue_re = '0;
  assign div1_rsqueue_re = '0;
  assign br1_rsqueue_re  = '0;


  logic                                    alu1_can_pop;
  logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] alu1_index_to_pop; // Chooses oldest instruction

  logic             alu1_popped_instruction_valid;
  alu_transaction_t alu1_popped_instruction;

  logic alu1_requested_to_pop;

  always_comb begin

    alu1_can_pop      = 1'b0;
    alu1_index_to_pop = '0;

    if(!alu1_rsqueue_empty) begin
      for(integer i = ALU1_RES_Q_DEPTH - 1; i >= 0; i--) begin  //choose oldest instruction
        if(!alu1_can_pop && alu1_valids[i] && alu1_rs1_readys[i] && alu1_rs2_readys[i]) begin
          alu1_can_pop      = 1'b1;
          alu1_index_to_pop = logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] ' (i); 
        end
      end
    end
  end

  always_ff @(posedge clk) begin
    if(rst) begin
      alu1_popped_instruction_valid <= 1'b0;
      alu1_popped_instruction       <= '0;
      alu1_requested_to_pop         <= 1'b0;
    end
    else if(alu1_requested_to_pop) begin
      alu1_requested_to_pop         <= 1'b0;
      alu1_popped_instruction_valid <= 1'b1;
      alu1_popped_instruction       <= alu1_rsqueue_rdata;
    end
    else if(!alu1_writeback_busy && alu1_can_pop) begin
      alu1_popped_instruction_valid <= 1'b0;
      alu1_rsqueue_read_index       <= alu1_index_to_pop;
      alu1_requested_to_pop         <= 1'b1;
    end
    else begin
      alu1_requested_to_pop         <= 1'b0;
      alu1_popped_instruction_valid <= 1'b0;
    end
  end 

endmodule : execute
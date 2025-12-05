module alu_fu
import centralized_params::*;
import rv32i_types::*;
(
  input  logic                                    clk,
  input  logic                                    rst,

  output logic                                    alu1_rsqueue_re0,
  output logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] alu1_rsqueue_read_index0,
  input  alu_transaction_t                        alu1_rsqueue_rdata0,
  input  logic                                    alu1_rsqueue_empty,
  output logic                                    alu1_rsqueue_re1,
  output logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] alu1_rsqueue_read_index1,
  input  alu_transaction_t                        alu1_rsqueue_rdata1,

  input  logic [1:0]                              alu1_rsqueue_ready_input  [ALU1_RES_Q_DEPTH],
  input  logic                                    alu1_rsqueue_valid_inputs [ALU1_RES_Q_DEPTH],
  input  logic                                    alu1_writeback_busy0,
  input  logic                                    alu1_writeback_busy1,
  output logic [PADDR_WIDTH-1:0]                  alu1_paddr1_0,
  output logic [PADDR_WIDTH-1:0]                  alu1_paddr2_0,
  input  logic [31:0]                             alu1_pdata1_0,
  input  logic [31:0]                             alu1_pdata2_0,

  output logic [PADDR_WIDTH-1:0]                  alu1_paddr1_1,
  output logic [PADDR_WIDTH-1:0]                  alu1_paddr2_1,
  input  logic [31:0]                             alu1_pdata1_1,
  input  logic [31:0]                             alu1_pdata2_1,

  output ex_wb_t                                  alu1_wb_out0,
  output ex_wb_t                                  alu1_wb_out1,

  input  logic                                    branch_mispredict
);

  logic [ALU1_RES_Q_DEPTH-1:0] alu1_rs1_readys;
  logic [ALU1_RES_Q_DEPTH-1:0] alu1_rs2_readys;
  logic [ALU1_RES_Q_DEPTH-1:0] alu1_valids;

  always_comb begin
    for(integer i = 0; i < ALU1_RES_Q_DEPTH; i++) begin
      alu1_rs1_readys[i] = alu1_rsqueue_ready_input [i][0];
      alu1_rs2_readys[i] = alu1_rsqueue_ready_input [i][1];
      alu1_valids    [i] = alu1_rsqueue_valid_inputs[i];
    end
  end

  logic [31:0] alu1_a0, alu1_b0;
  logic [31:0] alu1_out0;
  logic [2:0]  alu1_op0;

  logic [31:0] alu1_out_router0;

  alu alu0(
    .a      (alu1_a0),
    .b      (alu1_b0),
    .aluop  (alu1_op0),
    .aluout (alu1_out0)
  );

  logic                                    alu1_can_pop0;
  logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] alu1_index_to_pop0; // Chooses oldest instruction
  logic                                    alu1_can_pop1;
  logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] alu1_index_to_pop1; // Chooses second oldest instruction

  logic alu1_was_busy0;

  always_ff @(posedge clk) begin
    if(rst || branch_mispredict)
      alu1_was_busy0 <= 1'b0;
    else if(alu1_writeback_busy0)
      alu1_was_busy0 <= 1'b1;
    else if(!alu1_writeback_busy0 && alu1_was_busy0)
      alu1_was_busy0 <= 1'b0;
  end

  logic alu1_was_busy1;

  always_ff @(posedge clk) begin
    if(rst || branch_mispredict)
      alu1_was_busy1 <= 1'b0;
    else if(alu1_writeback_busy1)
      alu1_was_busy1 <= 1'b1;
    else if(!alu1_writeback_busy1 && alu1_was_busy1)
      alu1_was_busy1 <= 1'b0;
  end

  alu_transaction_t alu1_rsdata_hold0;

  always_ff @(posedge clk) begin
    if(rst || branch_mispredict)
      alu1_rsdata_hold0 <= '0;
    else if(alu1_writeback_busy0 && !alu1_was_busy0)
      alu1_rsdata_hold0 <= alu1_rsqueue_rdata0;
  end

  alu_transaction_t alu1_rsdata_hold1;

  always_ff @(posedge clk) begin
    if(rst || branch_mispredict)
      alu1_rsdata_hold1 <= '0;
    else if(alu1_writeback_busy1 && !alu1_was_busy1)
      alu1_rsdata_hold1 <= alu1_rsqueue_rdata1;
  end

  alu_transaction_t alu1_correct_rdata0;
  assign alu1_correct_rdata0 = alu1_was_busy0 ? alu1_rsdata_hold0 : alu1_rsqueue_rdata0;

  alu_transaction_t alu1_correct_rdata1;
  assign alu1_correct_rdata1 = alu1_was_busy1 ? alu1_rsdata_hold1 : alu1_rsqueue_rdata1;

  logic [$clog2(ALU1_RES_Q_DEPTH)-1:0] i_temp;

  always_comb begin : POPPING_FROM_QUEUE

    alu1_can_pop0            = 1'b0;
    alu1_index_to_pop0       = '0;
    alu1_rsqueue_re0         = 1'b0;
    alu1_rsqueue_read_index0 = '0;

    alu1_can_pop1            = 1'b0;
    alu1_index_to_pop1       = '0;
    alu1_rsqueue_re1         = 1'b0;
    alu1_rsqueue_read_index1 = '0;

    if(!alu1_writeback_busy0 && !alu1_rsqueue_empty) begin
      for(integer unsigned i = ALU1_RES_Q_DEPTH; i > 0; i--) begin  //choose oldest instruction
        if(alu1_valids[i-1] && alu1_rs1_readys[i-1] && alu1_rs2_readys[i-1]) begin
          alu1_can_pop0      = 1'b1;
          alu1_index_to_pop0 = $clog2(ALU1_RES_Q_DEPTH)' (i-1); 
        end
      end
    end

    if(!alu1_writeback_busy1 && !alu1_rsqueue_empty) begin
      for(integer unsigned i = ALU1_RES_Q_DEPTH; i > 0; i--) begin  //choose oldest instruction
        i_temp = $clog2(ALU1_RES_Q_DEPTH)'(i-1);
        if(alu1_valids[i-1] && alu1_rs1_readys[i-1] && alu1_rs2_readys[i-1] && (!alu1_can_pop0 || (alu1_can_pop0 && i_temp!= alu1_index_to_pop0))) begin
          alu1_can_pop1      = 1'b1;
          alu1_index_to_pop1 = $clog2(ALU1_RES_Q_DEPTH)' (i-1); 
        end
      end
    end

    if(alu1_can_pop0) begin
      alu1_rsqueue_re0         = 1'b1;
      alu1_rsqueue_read_index0 = alu1_index_to_pop0;
    end

    if(alu1_can_pop1) begin
      alu1_rsqueue_re1         = 1'b1;
      alu1_rsqueue_read_index1 = alu1_index_to_pop1;
    end
  end 

  always_comb begin : ALU1_OPERANDS
    alu1_wb_out0 = '0;

    alu1_paddr1_0     = alu1_correct_rdata0.paddr1;
    alu1_paddr2_0     = '0;
    if(alu1_rsqueue_rdata0.rs1_addr == '0) begin
      alu1_a0 = '0;
    end
    else begin
      alu1_a0          = alu1_pdata1_0;
    end
    alu1_b0          = '0;
    alu1_op0         = alu1_correct_rdata0.alu_operation;
    alu1_out_router0 = '0;

    if(alu1_correct_rdata0.is_lui) begin
      alu1_out_router0 = {(alu1_correct_rdata0.alu_t_imm[19:0]), {12{1'b0}}};
    end
    else if(alu1_correct_rdata0.is_auipc) begin
      alu1_out_router0 = alu1_correct_rdata0.pc + {(alu1_correct_rdata0.alu_t_imm[19:0]), {12{1'b0}}};
    end
    else if(alu1_correct_rdata0.is_alu_imm) begin
      alu1_b0  = {{20{alu1_correct_rdata0.alu_t_imm[11]}}, alu1_correct_rdata0.alu_t_imm[11:0]}; 
      //Change for SHIFTS if illegal instructions will be allowed

      alu1_out_router0 = alu1_out0;
    end
    else begin
      alu1_paddr2_0     = alu1_correct_rdata0.paddr2;
      if(alu1_rsqueue_rdata0.rs2_addr == '0) begin
        alu1_b0 = '0;
      end
      else begin
        alu1_b0          = alu1_pdata2_0;
      end
      alu1_out_router0 = alu1_out0;
    end

    alu1_wb_out0.valid     = alu1_correct_rdata0.valid;
    alu1_wb_out0.rd_v      = alu1_out_router0;
    alu1_wb_out0.pdest     = alu1_correct_rdata0.pdest;
    alu1_wb_out0.rd        = alu1_correct_rdata0.rd_addr;
    alu1_wb_out0.rob_index = alu1_correct_rdata0.rob_index;

    alu1_wb_out0.order = alu1_correct_rdata0.order;
    alu1_wb_out0.instr = alu1_correct_rdata0.instr;
    alu1_wb_out0.rs1_addr = alu1_correct_rdata0.rs1_addr;
    alu1_wb_out0.rs2_addr = alu1_correct_rdata0.rs2_addr;
    alu1_wb_out0.rs1_rdata = alu1_pdata1_0;
    alu1_wb_out0.rs2_rdata = alu1_pdata2_0;
    alu1_wb_out0.pc = alu1_correct_rdata0.pc;
    alu1_wb_out0.pc_next = alu1_correct_rdata0.pc_next;
  end

  logic [31:0] alu1_a1, alu1_b1;
  logic [31:0] alu1_out1;
  logic [2:0]  alu1_op1;

  logic [31:0] alu1_out_router1;

  alu alu1(
    .a      (alu1_a1),
    .b      (alu1_b1),
    .aluop  (alu1_op1),
    .aluout (alu1_out1)
  );

  always_comb begin : ALU1_OPERANDS_1
    alu1_wb_out1 = '0;

    alu1_paddr1_1     = alu1_correct_rdata1.paddr1;
    alu1_paddr2_1     = '0;
    if(alu1_rsqueue_rdata1.rs1_addr == '0) begin
      alu1_a1 = '0;
    end
    else begin
      alu1_a1          = alu1_pdata1_1;
    end
    alu1_b1          = '0;
    alu1_op1         = alu1_correct_rdata1.alu_operation;
    alu1_out_router1 = '0;

    if(alu1_correct_rdata1.is_lui) begin
      alu1_out_router1 = {(alu1_correct_rdata1.alu_t_imm[19:0]), {12{1'b0}}};
    end
    else if(alu1_correct_rdata1.is_auipc) begin
      alu1_out_router1 = alu1_correct_rdata1.pc + {(alu1_correct_rdata1.alu_t_imm[19:0]), {12{1'b0}}};
    end
    else if(alu1_correct_rdata1.is_alu_imm) begin
      alu1_b1  = {{20{alu1_correct_rdata1.alu_t_imm[11]}}, alu1_correct_rdata1.alu_t_imm[11:0]}; 
      //Change for SHIFTS if illegal instructions will be allowed

      alu1_out_router1 = alu1_out1;
    end
    else begin
      alu1_paddr2_1     = alu1_correct_rdata1.paddr2;
      if(alu1_rsqueue_rdata1.rs2_addr == '0) begin
        alu1_b1 = '0;
      end
      else begin
        alu1_b1          = alu1_pdata2_1;
      end
      alu1_out_router1 = alu1_out1;
    end

    alu1_wb_out1.valid     = alu1_correct_rdata1.valid;
    alu1_wb_out1.rd_v      = alu1_out_router1;
    alu1_wb_out1.pdest     = alu1_correct_rdata1.pdest;
    alu1_wb_out1.rd        = alu1_correct_rdata1.rd_addr;
    alu1_wb_out1.rob_index = alu1_correct_rdata1.rob_index;

    alu1_wb_out1.order = alu1_correct_rdata1.order;
    alu1_wb_out1.instr = alu1_correct_rdata1.instr;
    alu1_wb_out1.rs1_addr = alu1_correct_rdata1.rs1_addr;
    alu1_wb_out1.rs2_addr = alu1_correct_rdata1.rs2_addr;
    alu1_wb_out1.rs1_rdata = alu1_pdata1_1;
    alu1_wb_out1.rs2_rdata = alu1_pdata2_1;
    alu1_wb_out1.pc = alu1_correct_rdata1.pc;
    alu1_wb_out1.pc_next = alu1_correct_rdata1.pc_next;
  end

endmodule : alu_fu

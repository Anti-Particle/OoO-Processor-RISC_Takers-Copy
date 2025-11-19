module alu_fu
import centralized_params::*;
import rv32i_types::*;
(
  input  logic                                    clk,
  input  logic                                    rst,

  output logic                                    alu1_rsqueue_re,
  output logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] alu1_rsqueue_read_index,
  input  alu_transaction_t                        alu1_rsqueue_rdata,
  input  logic                                    alu1_rsqueue_empty,

  input  logic [1:0]                              alu1_rsqueue_ready_input  [ALU1_RES_Q_DEPTH],
  input  logic                                    alu1_rsqueue_valid_inputs [ALU1_RES_Q_DEPTH],
  input  logic                                    alu1_writeback_busy,
  output logic [PADDR_WIDTH-1:0]                  alu1_paddr1,
  output logic [PADDR_WIDTH-1:0]                  alu1_paddr2,
  input  logic [31:0]                             alu1_pdata1,
  input  logic [31:0]                             alu1_pdata2,

  output ex_wb_t                                  alu1_wb_out,

  input  logic                                    comm_branch_taken
);

  logic [31:0] alu1_a, alu1_b;
  logic [31:0] alu1_out;
  logic [2:0]  alu1_op;

  logic [31:0] alu1_out_router;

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

  alu alu1(
    .a      (alu1_a),
    .b      (alu1_b),
    .aluop  (alu1_op),
    .aluout (alu1_out)
  );

  logic                                    alu1_can_pop;
  logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] alu1_index_to_pop; // Chooses oldest instruction

  logic alu1_was_busy;

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken)
      alu1_was_busy <= 1'b0;
    else if(alu1_writeback_busy)
      alu1_was_busy <= 1'b1;
    else if(!alu1_writeback_busy && alu1_was_busy)
      alu1_was_busy <= 1'b0;
  end

  alu_transaction_t alu1_rsdata_hold;

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken)
      alu1_rsdata_hold <= '0;
    else if(alu1_writeback_busy && !alu1_was_busy)
      alu1_rsdata_hold <= alu1_rsqueue_rdata;
  end

  alu_transaction_t alu1_correct_rdata;
  assign alu1_correct_rdata = alu1_was_busy ? alu1_rsdata_hold : alu1_rsqueue_rdata;

  always_comb begin : POPPING_FROM_QUEUE

    alu1_can_pop            = 1'b0;
    alu1_index_to_pop       = '0;
    alu1_rsqueue_re         = 1'b0;
    alu1_rsqueue_read_index = '0;

    if(!alu1_writeback_busy && !alu1_rsqueue_empty) begin
      for(integer unsigned i = ALU1_RES_Q_DEPTH; i > 0; i--) begin  //choose oldest instruction
        if(!alu1_can_pop && alu1_valids[i-1] && alu1_rs1_readys[i-1] && alu1_rs2_readys[i-1]) begin
          alu1_can_pop      = 1'b1;
          alu1_index_to_pop = $clog2(ALU1_RES_Q_DEPTH)' (i-1); 
        end
      end
    end

    if(alu1_can_pop) begin
      alu1_rsqueue_re         = 1'b1;
      alu1_rsqueue_read_index = alu1_index_to_pop;
    end
  end 

  always_comb begin : ALU1_OPERANDS
    alu1_wb_out = '0;

    alu1_paddr1     = alu1_correct_rdata.paddr1;
    alu1_paddr2     = '0;
    if(alu1_rsqueue_rdata.rs1_addr == '0) begin
      alu1_a = '0;
    end
    else begin
      alu1_a          = alu1_pdata1;
    end
    alu1_b          = '0;
    alu1_op         = alu1_correct_rdata.alu_operation;
    alu1_out_router = '0;

    if(alu1_correct_rdata.is_lui) begin
      alu1_out_router = {(alu1_correct_rdata.alu_t_imm[19:0]), {12{1'b0}}};
    end
    else if(alu1_correct_rdata.is_auipc) begin
      alu1_out_router = alu1_correct_rdata.pc + {(alu1_correct_rdata.alu_t_imm[19:0]), {12{1'b0}}};
    end
    else if(alu1_correct_rdata.is_alu_imm) begin
      alu1_b  = {{20{alu1_correct_rdata.alu_t_imm[11]}}, alu1_correct_rdata.alu_t_imm[11:0]}; 
      //Change for SHIFTS if illegal instructions will be allowed

      alu1_out_router = alu1_out;
    end
    else begin
      alu1_paddr2     = alu1_correct_rdata.paddr2;
      if(alu1_rsqueue_rdata.rs2_addr == '0) begin
        alu1_b = '0;
      end
      else begin
        alu1_b          = alu1_pdata2;
      end
      alu1_out_router = alu1_out;
    end

    alu1_wb_out.valid     = alu1_correct_rdata.valid;
    alu1_wb_out.rd_v      = alu1_out_router;
    alu1_wb_out.pdest     = alu1_correct_rdata.pdest;
    alu1_wb_out.rd        = alu1_correct_rdata.rd_addr;
    alu1_wb_out.rob_index = alu1_correct_rdata.rob_index;

    alu1_wb_out.order = alu1_correct_rdata.order;
    alu1_wb_out.instr = alu1_correct_rdata.instr;
    alu1_wb_out.rs1_addr = alu1_correct_rdata.rs1_addr;
    alu1_wb_out.rs2_addr = alu1_correct_rdata.rs2_addr;
    alu1_wb_out.rs1_rdata = alu1_pdata1;
    alu1_wb_out.rs2_rdata = alu1_pdata2;
    alu1_wb_out.pc = alu1_correct_rdata.pc;
    alu1_wb_out.pc_next = alu1_correct_rdata.pc_next;
  end

endmodule : alu_fu

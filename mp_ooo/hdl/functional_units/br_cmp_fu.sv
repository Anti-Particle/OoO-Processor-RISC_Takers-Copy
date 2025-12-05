module br_cmp_fu
import centralized_params::*;
import rv32i_types::*;
(
  input  logic                                    clk,
  input  logic                                    rst,

  output logic                                    br1_rsqueue_re,
  output logic [$clog2(BR1_RES_Q_DEPTH) - 1 : 0]  br1_rsqueue_read_index,
  input  br_cmp_transaction_t                     br1_rsqueue_rdata,
  input  logic                                    br1_rsqueue_empty,

  input  logic [1:0]                              br1_rsqueue_ready_input  [BR1_RES_Q_DEPTH],
  input  logic                                    br1_rsqueue_valid_inputs [BR1_RES_Q_DEPTH],
  input  logic                                    br1_writeback_busy,
  output logic [PADDR_WIDTH-1:0]                  br1_paddr1,
  output logic [PADDR_WIDTH-1:0]                  br1_paddr2,
  input  logic [31:0]                             br1_pdata1,
  input  logic [31:0]                             br1_pdata2,

  output ex_wb_t                                  br1_wb_out,

  input  logic                                    branch_mispredict
);

  logic [31:0] real_jalr_addr;

  logic [31:0] cmp1_a, cmp1_b;
  logic        cmp1_out;
  logic [2:0]  cmp1_op;

  logic [31:0] cmp1_out_router;

  logic [BR1_RES_Q_DEPTH-1:0]  br1_rs1_readys;
  logic [BR1_RES_Q_DEPTH-1:0]  br1_rs2_readys;
  logic [BR1_RES_Q_DEPTH-1:0]  br1_valids;

  always_comb begin
    for(integer i = 0; i < BR1_RES_Q_DEPTH; i++) begin
      br1_rs1_readys[i]  = br1_rsqueue_ready_input [i][0];
      br1_rs2_readys[i]  = br1_rsqueue_ready_input [i][1];
      br1_valids    [i]  = br1_rsqueue_valid_inputs[i];
    end
  end

  cmp cmp1(
    .a      (cmp1_a),
    .b      (cmp1_b),
    .cmpop  (cmp1_op),
    .cmpout (cmp1_out)
  );

  logic                                    br1_can_pop;
  logic [$clog2(BR1_RES_Q_DEPTH) - 1 : 0]  br1_index_to_pop; // Chooses oldest instruction

  logic br1_was_busy;

  always_ff @(posedge clk) begin
    if(rst || branch_mispredict)
      br1_was_busy <= 1'b0;
    else if(br1_writeback_busy)
      br1_was_busy <= 1'b1;
    else if(!br1_writeback_busy && br1_was_busy)
      br1_was_busy <= 1'b0;
  end

  br_cmp_transaction_t br1_rsdata_hold;

  always_ff @(posedge clk) begin
    if(rst || branch_mispredict)
      br1_rsdata_hold <= '0;
    else if(br1_writeback_busy && !br1_was_busy)
      br1_rsdata_hold <= br1_rsqueue_rdata;
  end

  br_cmp_transaction_t br1_correct_rdata;
  assign br1_correct_rdata = br1_was_busy ? br1_rsdata_hold : br1_rsqueue_rdata;

  always_comb begin : POPPING_FROM_QUEUES
    br1_can_pop       = 1'b0;
    br1_index_to_pop  = '0;
    br1_rsqueue_re    = 1'b0;
    br1_rsqueue_read_index  = '0;

    if(!br1_writeback_busy && !br1_rsqueue_empty) begin
      for(integer unsigned i = BR1_RES_Q_DEPTH; i > 0; i--) begin  //choose oldest instruction
        if(br1_valids[i-1] && br1_rs1_readys[i-1] && br1_rs2_readys[i-1]) begin
          br1_can_pop      = 1'b1;
          br1_index_to_pop = $clog2(BR1_RES_Q_DEPTH)' (i-1); 
        end
      end
    end

    if(br1_can_pop) begin
      br1_rsqueue_re         = 1'b1;
      br1_rsqueue_read_index = br1_index_to_pop;
    end
  end 

  always_comb begin : BR1_OPERANDS
    br1_wb_out = '0;
    real_jalr_addr = '0;
    
    br1_paddr1      = br1_correct_rdata.paddr1;
    br1_paddr2      = br1_correct_rdata.paddr2;
    if(br1_rsqueue_rdata.rs1_addr == '0) begin
      cmp1_a = '0;
    end
    else begin
      cmp1_a          = br1_pdata1;
    end
    cmp1_b          = '0;
    cmp1_op         = br1_correct_rdata.cmp_operation;
    cmp1_out_router = '0;

    if(br1_correct_rdata.is_jal) begin
      cmp1_out_router = br1_correct_rdata.pc_next;
      br1_wb_out.branch_taken = 1'b0; // Taken care of in fetch
    end
    else if(br1_correct_rdata.is_jalr) begin
      cmp1_out_router = br1_correct_rdata.pc_next;
      //br1_wb_out.branch_taken = 1'b1;
    end
    else if(br1_correct_rdata.is_branch) begin
      if(br1_rsqueue_rdata.rs2_addr != 0) begin
        cmp1_b = br1_pdata2;
      end
      cmp1_out_router = {{31{1'b0}}, cmp1_out};
      br1_wb_out.branch_taken = cmp1_out;
    end
    else if(!br1_correct_rdata.is_branch) begin
      if(br1_correct_rdata.slt_type == slti_oper || br1_correct_rdata.slt_type == sltiu_oper) begin
        cmp1_b          = {{20{br1_correct_rdata.br_cmp_imm[11]}}, br1_correct_rdata.br_cmp_imm[11:0]};
        cmp1_out_router = {{31{1'b0}}, cmp1_out};
      end
      else if(br1_correct_rdata.slt_type == slt_oper || br1_correct_rdata.slt_type == sltu_oper) begin
        br1_paddr2      = br1_correct_rdata.paddr2;
        if(br1_rsqueue_rdata.rs2_addr == '0) begin
          cmp1_b = '0;
        end
        else begin
          cmp1_b          = br1_pdata2;
        end
        cmp1_out_router = {{31{1'b0}}, cmp1_out};
      end
    end

    br1_wb_out.valid     = br1_correct_rdata.valid;
    // br1_wb_out.valid = '0;  // Just for cp1, will eventually change
    br1_wb_out.rd_v      = cmp1_out_router;
    br1_wb_out.pdest     = br1_correct_rdata.pdest;
    br1_wb_out.rd        = br1_correct_rdata.rd_addr;
    br1_wb_out.rob_index = br1_correct_rdata.rob_index;

    br1_wb_out.order     = br1_correct_rdata.order;
    br1_wb_out.instr     = br1_correct_rdata.instr;
    br1_wb_out.rs1_addr  = br1_correct_rdata.rs1_addr;
    br1_wb_out.rs2_addr  = br1_correct_rdata.rs2_addr;
    br1_wb_out.rs1_rdata = br1_pdata1;
    br1_wb_out.rs2_rdata = br1_pdata2;
    br1_wb_out.pc        = br1_correct_rdata.pc;
    br1_wb_out.branch_prediction = br1_correct_rdata.branch_prediction;
    if(br1_correct_rdata.is_branch && cmp1_out) begin
      br1_wb_out.pc_next = br1_correct_rdata.pc + br1_correct_rdata.br_offset;
    end
    else if(br1_correct_rdata.is_branch && !cmp1_out) begin
      br1_wb_out.pc_next = br1_correct_rdata.pc + 32'd4;
    end
    else if(br1_correct_rdata.is_jal) begin
      br1_wb_out.pc_next = br1_correct_rdata.pc + {{11{br1_correct_rdata.jal_imm[20]}}, br1_correct_rdata.jal_imm[20:1], 1'b0};
      br1_wb_out.rd_v    = br1_correct_rdata.pc_next;
    end
    else if(br1_correct_rdata.is_jalr) begin
      real_jalr_addr = (br1_wb_out.rs1_rdata + {{20{br1_correct_rdata.br_cmp_imm[11]}}, br1_correct_rdata.br_cmp_imm[11:0]}) & 32'hFFFF_FFFE;

      if(br1_correct_rdata.branch_prediction) begin
        if(br1_correct_rdata.pc_next[31:1] != real_jalr_addr[31:1])
          br1_wb_out.branch_taken = 1'b1;
        else 
          br1_wb_out.branch_taken = 1'b0;
      end
      else
        br1_wb_out.branch_taken = 1'b1;

      br1_wb_out.pc_next = real_jalr_addr;
      br1_wb_out.rd_v    = br1_correct_rdata.pc_next;
    end
    else begin
      br1_wb_out.pc_next = br1_correct_rdata.pc_next;
    end
  end

endmodule : br_cmp_fu

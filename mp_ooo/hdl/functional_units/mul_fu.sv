module mul_fu
import centralized_params::*;
import rv32i_types::*;
(
  input  logic                                    clk,
  input  logic                                    rst,
  
  output logic                                    mul1_rsqueue_re,
  output logic [$clog2(MUL1_RES_Q_DEPTH) - 1 : 0] mul1_rsqueue_read_index,
  input  mul_transaction_t                        mul1_rsqueue_rdata,
  input  logic                                    mul1_rsqueue_empty,

  input  logic [1:0]                              mul1_rsqueue_ready_input  [MUL1_RES_Q_DEPTH],
  input  logic                                    mul1_rsqueue_valid_inputs [MUL1_RES_Q_DEPTH],
  input  logic                                    mul1_writeback_busy,
  output logic [PADDR_WIDTH-1:0]                  mul1_paddr1,
  output logic [PADDR_WIDTH-1:0]                  mul1_paddr2,
  input  logic [31:0]                             mul1_pdata1,
  input  logic [31:0]                             mul1_pdata2,

  output ex_wb_t                                  mul1_wb_out,

  input  logic                                    comm_branch_taken
);

  logic [32:0] mul1_a;
  logic [32:0] mul1_b;
  logic [65:0] mul1_full_res;
  logic        mul1_stall;
  logic        mul1_begin;
  logic        mul1_begin_pulse;
  logic        mul1_finished;
  logic [1:0]  remember_mul1_op;
  logic        remember_mul1_valid;
  logic        mul1_went_to_wb;
  logic        mul1_busy;

  assign mul1_stall = 1'b0;

  logic [MUL1_RES_Q_DEPTH-1:0] mul1_rs1_readys;
  logic [MUL1_RES_Q_DEPTH-1:0] mul1_rs2_readys;
  logic [MUL1_RES_Q_DEPTH-1:0] mul1_valids;

  always_comb begin
    for(integer i = 0; i < MUL1_RES_Q_DEPTH; i++) begin
      mul1_rs1_readys[i] = mul1_rsqueue_ready_input [i][0];
      mul1_rs2_readys[i] = mul1_rsqueue_ready_input [i][1];
      mul1_valids    [i] = mul1_rsqueue_valid_inputs[i];
    end
  end

  DW_mult_seq #(
    .a_width    (33),
    .b_width    (33),
    .tc_mode    (MUL1_TC_MODE),
    .num_cyc    (MUL1_NUM_CYC),
    .rst_mode   (MUL1_RST_MODE),
    .input_mode (MUL1_INP_MODE),
    .output_mode(MUL1_OUT_MODE),
    .early_start(MUL1_EARLY_START)
  ) multiplier1 (
    .clk      (clk),
    .rst_n    (~rst),
    .hold     (mul1_stall),
    .start    (mul1_begin),
    .a        (mul1_a),
    .b        (mul1_b),
    .complete (mul1_finished),
    .product  (mul1_full_res)
  );

  logic                                    mul1_can_pop;
  logic [$clog2(MUL1_RES_Q_DEPTH) - 1 : 0] mul1_index_to_pop; // Chooses oldest instruction

  logic mul1_just_popped;

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken)
      mul1_just_popped <= 1'b0;
    else if(!mul1_finished)
      mul1_just_popped <= 1'b0;
    else if(mul1_can_pop)
      mul1_just_popped <= 1'b1;
  end


  logic mul1_was_busy;

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken)
      mul1_was_busy <= 1'b0;
    else if(mul1_writeback_busy)
      mul1_was_busy <= 1'b1;
    else if(!mul1_writeback_busy && mul1_was_busy)
      mul1_was_busy <= 1'b0;
  end

  mul_transaction_t mul1_rsdata_hold;

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken)
      mul1_rsdata_hold <= '0;
    else if(mul1_writeback_busy && !mul1_was_busy)
      mul1_rsdata_hold <= mul1_rsqueue_rdata;
  end

  mul_transaction_t mul1_correct_rdata;
  assign mul1_correct_rdata = mul1_was_busy ? mul1_rsdata_hold : mul1_rsqueue_rdata;

  always_comb begin : POPPING_FROM_QUEUES

    mul1_can_pop            = 1'b0;
    mul1_index_to_pop       = '0;
    mul1_rsqueue_re         = 1'b0;
    mul1_rsqueue_read_index = '0;

    if(!mul1_writeback_busy && !mul1_rsqueue_empty && mul1_finished) begin
      for(integer unsigned i = MUL1_RES_Q_DEPTH; i > 0; i--) begin  //choose oldest instruction
        if(!mul1_can_pop && mul1_valids[i-1] && mul1_rs1_readys[i-1] && mul1_rs2_readys[i-1]) begin
          mul1_can_pop      = 1'b1;
          mul1_index_to_pop = $clog2(MUL1_RES_Q_DEPTH)' (i-1); 
        end
      end
    end

    if(mul1_can_pop && !mul1_just_popped) begin
      mul1_rsqueue_re         = 1'b1;
      mul1_rsqueue_read_index = mul1_index_to_pop;
    end
  end 

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken)
      mul1_busy <= 1'b0;
    else if(mul1_begin)
      mul1_busy <= 1'b1;
    else if(mul1_finished)
      mul1_busy <= 1'b0;
  end

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken) begin
      remember_mul1_op      <= '0;
      mul1_wb_out[103:0]    <= '0;
      remember_mul1_valid   <= 1'b0;
    end
    else if(mul1_begin) begin
      remember_mul1_op      <= mul1_correct_rdata.mul_operation;
      remember_mul1_valid   <= 1'b1;
    end
    else if(mul1_finished && !mul1_writeback_busy) begin
      remember_mul1_valid   <= 1'b0;
    end
  end

  always_comb begin : MUL1_OPERANDS
    mul1_paddr1 = mul1_correct_rdata.paddr1;
    mul1_paddr2 = mul1_correct_rdata.paddr2;
    if(mul1_rsqueue_rdata.rs1_addr == '0) begin 
      mul1_a[31:0] = '0;
    end
    else begin
     mul1_a[31:0] = mul1_pdata1;
    end
    if(mul1_rsqueue_rdata.rs2_addr == '0) begin
      mul1_b[31:0] = '0;
    end
    else begin
    mul1_b[31:0] = mul1_pdata2;
    end

    unique case(mul1_correct_rdata.mul_operation)
      sig_sig_lo, sig_sig_hi: begin
        mul1_a[32] = mul1_a[31];
        mul1_b[32] = mul1_b[31];
      end
      sig_uns_hi: begin
        mul1_a[32] = mul1_a[31];
        mul1_b[32] = 1'b0;
      end
      uns_uns_hi: begin
        mul1_a[32] = 1'b0;
        mul1_b[32] = 1'b0;
      end
      default: begin
        mul1_a[32] = 1'bx;
        mul1_b[32] = 1'bx;
      end
    endcase

    if(!mul1_busy && !mul1_rsqueue_empty)
      if(mul1_correct_rdata.valid && mul1_correct_rdata.rs1_ready && mul1_correct_rdata.rs2_ready) begin
        mul1_begin_pulse = 1'b1;
      end
      else begin
        mul1_begin_pulse = 1'b0;
      end
    else
      mul1_begin_pulse = 1'b0;
  end

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken)
      mul1_begin <= '0;
    else if(mul1_begin_pulse && !mul1_begin)
      mul1_begin <= mul1_begin_pulse && !mul1_begin;
    else
      mul1_begin <= '0;
  end

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken) begin
      mul1_wb_out.valid <= 1'b0;
      mul1_wb_out.rd_v  <= '0;
      mul1_wb_out.branch_taken <= 1'b0;
    end
    else begin
      if(mul1_finished && remember_mul1_valid && !mul1_writeback_busy) begin
        mul1_wb_out.valid <= 1'b1;

        mul1_wb_out.order <= mul1_correct_rdata.order;
        mul1_wb_out.instr <= mul1_correct_rdata.instr;
        mul1_wb_out.rs1_addr <= mul1_correct_rdata.rs1_addr;
        mul1_wb_out.rs2_addr <= mul1_correct_rdata.rs2_addr;
        mul1_wb_out.rs1_rdata <= mul1_pdata1;
        mul1_wb_out.rs2_rdata <= mul1_pdata2;
        mul1_wb_out.pc <= mul1_correct_rdata.pc;
        mul1_wb_out.pc_next <= mul1_correct_rdata.pc_next;
        mul1_wb_out.pdest     <= mul1_correct_rdata.pdest;
        mul1_wb_out.rd        <= mul1_correct_rdata.rd_addr;
        mul1_wb_out.rob_index <= mul1_correct_rdata.rob_index;

        unique case(remember_mul1_op)
          sig_sig_lo: begin
            mul1_wb_out.rd_v <= mul1_full_res[31:0];
          end
          sig_sig_hi, sig_uns_hi, uns_uns_hi: begin
            mul1_wb_out.rd_v <= mul1_full_res[63:32];
          end
          default: begin
            mul1_wb_out.rd_v <= 'x;
          end
        endcase
      end
      else if(!mul1_writeback_busy && mul1_wb_out.valid) begin
        mul1_wb_out.valid <= 1'b0;
        mul1_wb_out.rd_v  <= '0;
      end
    end
  end

endmodule : mul_fu

module div_fu
import centralized_params::*;
import rv32i_types::*;
(
  input  logic                                    clk,
  input  logic                                    rst,

  output logic                                    div1_rsqueue_re,
  output logic [$clog2(DIV1_RES_Q_DEPTH) - 1 : 0] div1_rsqueue_read_index,
  input  div_transaction_t                        div1_rsqueue_rdata,
  input  logic                                    div1_rsqueue_empty,

  input logic div1_rsqueue_actually_empty,

  input  logic [1:0]                              div1_rsqueue_ready_input  [DIV1_RES_Q_DEPTH],
  input  logic                                    div1_rsqueue_valid_inputs [DIV1_RES_Q_DEPTH],
  input  logic                                    div1_writeback_busy,
  output logic [PADDR_WIDTH-1:0]                  div1_paddr1,
  output logic [PADDR_WIDTH-1:0]                  div1_paddr2,
  input  logic [31:0]                             div1_pdata1,
  input  logic [31:0]                             div1_pdata2,

  output ex_wb_t                                  div1_wb_out,

  input  logic                                    comm_branch_taken
);

  logic [32:0] div1_a;
  logic [32:0] div1_b;
  logic [32:0] div1_quot;
  logic [32:0] div1_rem;
  logic        div1_stall;
  logic        div1_begin;
  logic        div1_begin_pulse;
  logic        div1_finished;
  logic [1:0]  remember_div1_op;
  logic        remember_div1_valid;
  logic        div1_went_to_wb;
  logic        div1_busy;
  logic        div1_div0;
  logic [31:0] remember_div1_pdata1;

  logic tempVar;
  assign tempVar = div1_rsqueue_actually_empty;

  assign div1_stall = 1'b0;

  logic [DIV1_RES_Q_DEPTH-1:0] div1_rs1_readys;
  logic [DIV1_RES_Q_DEPTH-1:0] div1_rs2_readys;
  logic [DIV1_RES_Q_DEPTH-1:0] div1_valids;

  always_comb begin
    for(integer i = 0; i < DIV1_RES_Q_DEPTH; i++) begin
      div1_rs1_readys[i] = div1_rsqueue_ready_input [i][0];
      div1_rs2_readys[i] = div1_rsqueue_ready_input [i][1];
      div1_valids    [i] = div1_rsqueue_valid_inputs[i];
    end
  end

  DW_div_seq #(
    .a_width     (33),
    .b_width     (33),
    .tc_mode     (DIV1_TC_MODE),
    .num_cyc     (DIV1_NUM_CYC),
    .rst_mode    (DIV1_RST_MODE),
    .input_mode  (DIV1_INP_MODE),
    .output_mode (DIV1_OUT_MODE),
    .early_start (DIV1_EARLY_START)
  ) divider1 (
    .clk         (clk),
    .rst_n       (~rst),
    .hold        (div1_stall),
    .start       (div1_begin),
    .a           (div1_a),
    .b           (div1_b),
    .complete    (div1_finished),
    .divide_by_0 (div1_div0),
    .quotient    (div1_quot),
    .remainder   (div1_rem)
  );

  logic                                    div1_can_pop;
  logic [$clog2(DIV1_RES_Q_DEPTH) - 1 : 0] div1_index_to_pop; // Chooses oldest instruction

  logic [31:0]  dividend_edge_case;
  assign dividend_edge_case = 32'h80000000; // -2^(31)
  logic [31:0]  divisor_edge_case;
  assign divisor_edge_case  = '1;  // -1 

  logic [63:0] hold_order;

  logic div1_was_busy;
  div_transaction_t div1_rsdata_hold;

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken)
      div1_was_busy <= 1'b0;
    else if(div1_writeback_busy)
      div1_was_busy <= 1'b1;
    else if(!div1_writeback_busy && div1_was_busy)
      div1_was_busy <= 1'b0;
  end

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken)
      div1_rsdata_hold <= '0;
    else if(div1_writeback_busy && !div1_was_busy)
      div1_rsdata_hold <= div1_rsqueue_rdata;
  end
  
  div_transaction_t div1_correct_rdata;
  assign div1_correct_rdata = div1_was_busy ? div1_rsdata_hold : div1_rsqueue_rdata;

  logic is_overflow_edge_case;
  assign is_overflow_edge_case = (div1_correct_rdata.div_operation[0] == 1'b0) && 
                                 (div1_pdata1 == dividend_edge_case) &&
                                 (div1_pdata2 == divisor_edge_case);
  //div1_correct_rdata.div_operation[0] == 1'b0 for both signed div and signed rem and 1 for unsigned
  logic remember_overflow_edge_case;

  logic div1_just_popped;

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken)
      div1_just_popped <= 1'b0;
    else if(!div1_finished)
      div1_just_popped <= 1'b0;
    else if(div1_can_pop)
      div1_just_popped <= 1'b1;
  end

  always_comb begin : POPPING_FROM_QUEUES

    div1_can_pop            = 1'b0;
    div1_index_to_pop       = '0;
    div1_rsqueue_re         = 1'b0;
    div1_rsqueue_read_index = '0;

    //DIV1
    if(!div1_writeback_busy && !div1_rsqueue_empty && div1_finished) begin
      for(integer unsigned i = DIV1_RES_Q_DEPTH; i > 0; i--) begin  //choose oldest instruction
        if(div1_valids[i-1] && div1_rs1_readys[i-1] && div1_rs2_readys[i-1]) begin
          div1_can_pop      = 1'b1;
          div1_index_to_pop = $clog2(DIV1_RES_Q_DEPTH)' (i-1);  
        end
      end
    end

    if(div1_can_pop && !div1_just_popped) begin
      div1_rsqueue_re         = 1'b1;
      div1_rsqueue_read_index = div1_index_to_pop;
    end
  end 

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken)
      div1_busy <= 1'b0;
    else if(div1_begin)
      div1_busy <= 1'b1;
    else if(div1_finished)
      div1_busy <= 1'b0;
  end
  
  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken) begin
      remember_div1_op      <= '0;
      div1_wb_out[103:0] <= '0;
      remember_div1_valid   <= 1'b0;
    end
    else if(div1_begin) begin
      remember_div1_op      <= div1_correct_rdata.div_operation;
      remember_div1_valid   <= 1'b1;
      remember_div1_pdata1  <= div1_pdata1;
    end
    else if(div1_finished && !div1_writeback_busy) begin
      remember_div1_valid   <= 1'b0;
    end
  end

  always_comb begin : DIV1_OPERANDS
    div1_paddr1 = div1_correct_rdata.paddr1;
    div1_paddr2 = div1_correct_rdata.paddr2;
    if(div1_rsqueue_rdata.rs1_addr == '0) begin
      div1_a[31:0] = '0;
    end
    else begin
    div1_a[31:0] = div1_pdata1;
    end
    if(div1_rsqueue_rdata.rs2_addr == '0) begin
      div1_b[31:0] = '0;
    end
    else begin
    div1_b[31:0] = div1_pdata2;
    end

    unique case(div1_correct_rdata.div_operation)
      sig_div, sig_rem: begin
        div1_a[32] = div1_a[31];
        div1_b[32] = div1_b[31];
      end
      uns_div, uns_rem: begin
        div1_a[32] = 1'b0;
        div1_b[32] = 1'b0;
      end
      default: begin
        div1_a[32] = 1'bx;
        div1_b[32] = 1'bx;
      end
    endcase

    if(!div1_busy && !div1_rsqueue_empty) begin // && not actually empty?
      if(div1_correct_rdata.valid && div1_correct_rdata.rs1_ready && div1_correct_rdata.rs2_ready) begin
        div1_begin_pulse = 1'b1;
      end
      else begin
        div1_begin_pulse = 1'b0;
      end
    end
    else
      div1_begin_pulse = 1'b0;
  end

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken)
      div1_begin <= '0;
    else begin
      if(div1_begin_pulse && !div1_begin) begin
        div1_begin <= 1'b1;
        remember_overflow_edge_case <= is_overflow_edge_case;
      end
      else
        div1_begin <= 1'b0;
    end
  end

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken) begin
      div1_wb_out.valid <= 1'b0;
      div1_wb_out.rd_v  <= '0;
      div1_wb_out.branch_taken <= 1'b0;
      hold_order <= '0;
    end
    else begin
      if(div1_finished && remember_div1_valid && !div1_writeback_busy) begin
        div1_wb_out.valid <= 1'b1;

        div1_wb_out.order     <= div1_correct_rdata.order;
        hold_order <= div1_correct_rdata.order;
        div1_wb_out.instr     <= div1_correct_rdata.instr;
        div1_wb_out.rs1_addr  <= div1_correct_rdata.rs1_addr;
        div1_wb_out.rs2_addr  <= div1_correct_rdata.rs2_addr;
        div1_wb_out.rs1_rdata <= div1_pdata1;
        div1_wb_out.rs2_rdata <= div1_pdata2;
        div1_wb_out.pc        <= div1_correct_rdata.pc;
        div1_wb_out.pc_next   <= div1_correct_rdata.pc_next;
        div1_wb_out.pdest     <= div1_correct_rdata.pdest;
        div1_wb_out.rd        <= div1_correct_rdata.rd_addr;
        div1_wb_out.rob_index <= div1_correct_rdata.rob_index;

        unique case(remember_div1_op)
          sig_div: begin
            if(div1_div0)
              div1_wb_out.rd_v <= '1;
            else if(remember_overflow_edge_case)
              div1_wb_out.rd_v <= dividend_edge_case;
            else 
              div1_wb_out.rd_v <= div1_quot[31:0];
          end
          uns_div: begin
            if(div1_div0)
              div1_wb_out.rd_v <= '1;
            else
              div1_wb_out.rd_v <= div1_quot[31:0];
          end
          sig_rem: begin
            if(div1_div0)
              div1_wb_out.rd_v <= remember_div1_pdata1;
            else if(remember_overflow_edge_case)
              div1_wb_out.rd_v <= '0;
            else 
              div1_wb_out.rd_v <= div1_rem[31:0];
          end
          uns_rem: begin
            if(div1_div0)
              div1_wb_out.rd_v <= remember_div1_pdata1;
            else
              div1_wb_out.rd_v <= div1_rem[31:0];
          end
          default: begin
            div1_wb_out.rd_v <= 'x;
          end
        endcase
      end
      else if(!div1_writeback_busy && div1_wb_out.valid) begin
        div1_wb_out.valid <= 1'b0;
        div1_wb_out.rd_v  <= '0;
      end
      // else if !div1_writeback_busy and order is same as validated data
    end
  end

endmodule : div_fu

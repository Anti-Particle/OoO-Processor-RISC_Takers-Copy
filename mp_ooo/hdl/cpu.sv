module cpu
import rv32i_types::*;
import centralized_params::*;
(
    input   logic               clk,
    input   logic               rst,

    output  logic   [31:0]      bmem_addr,
    output  logic               bmem_read,
    output  logic               bmem_write,
    output  logic   [63:0]      bmem_wdata,
    input   logic               bmem_ready,

    input   logic   [31:0]      bmem_raddr,
    input   logic   [63:0]      bmem_rdata,
    input   logic               bmem_rvalid
);

  //logic [31:0] inst_rdata;
  ex_wb_t alu1_wb_out0, alu1_wb_out0_next;
  ex_wb_t mul1_wb_out, mul1_wb_out_next;
  ex_wb_t div1_wb_out, div1_wb_out_next;
  ex_wb_t br1_wb_out, br1_wb_out_next;
  ex_wb_t mem1_wb_out, mem1_wb_out_next;
  ex_wb_t alu1_wb_out1, alu1_wb_out1_next;

  // Fetch signals

  logic [31:0] pc;
  logic [31:0] pc_next;
  logic [63:0] order;
  logic jal_detected;
  logic [31:0] jal_new_pc;

  // Inst Cache CPU side signals
  logic   [31:0]  inst_addr;
  logic           inst_read;
  logic           inst_resp;
  logic [255:0]   inst_line;
  logic [31:0]    inst_addr_latch;
  logic           icache_ready;
  logic [31:0]    pc_monitor;

  // Data Cache CPU side signals
  logic   [31:0]  dmem_addr;
  logic   [3:0]   dmem_rmask;
  logic   [3:0]   dmem_wmask;
  logic   [31:0]  dmem_rdata;
  logic   [31:0]  dmem_wdata;
  logic           dmem_resp;
  logic [255:0]   data_line;
  logic [31:0]    dmem_raddr;

  logic dfp_resp;

  logic [255:0] data_line_sink;
  assign data_line_sink = data_line;

  logic fl_full;
  logic fl_almost_full;

  logic [PADDR_WIDTH-1:0] rrat_data[32];

  // Instruction Queue signals
  i_queue_t i_queue_input0, i_queue_input1, i_queue_output0, i_queue_output1, last_inst;
  logic instruction_queue_empty;
  logic instr0_valid, instr1_valid;

  // Decode signals
  logic [63:0] decode_instr;

  // Stage registers
  id_rn_t id_rn_reg0, id_rn_reg_next0;
  id_rn_t id_rn_reg1, id_rn_reg_next1;
  rn_is_t rn_is_reg0, rn_is_reg_next0; // From Rename to Isuue
  rn_is_t rn_is_reg1, rn_is_reg_next1;
  //Issue -> Queues -> Exec pulls from Queues, no Pipeline Reg
  // ex_wb_t ex_wb_reg0, ex_wb_reg_next0;
  // ex_wb_t ex_wb_reg1, ex_wb_reg_next1;

  // Stall signals
  logic fetch_stall;
  logic cache_mem_stall;
  logic issue_stall;
  logic rob_rn_stall;
  logic decode_stall;
  logic fl_rn_stall;  // Free list is empty
  logic stall_branch, stall_div, stall_alu0, stall_alu1, stall_mem, stall_mul; // Backpressure from writeback if selecting other functional unit - reg should hold value

  // ROB/RENAME LOGIC - TO BE IMPLEMENTED IN RENAME
  logic rn_rob_status0;  // Set to 1 when wanting to allocate, otherwise 0, output from rename
  rob_type rn_rob_input0;  // Output from rename, struct with necessary fields set
  logic rn_rob_status1;  // Set to 1 when wanting to allocate, otherwise 0, output from rename
  rob_type rn_rob_input1;  // Output from rename, struct with necessary fields set

  logic rob_almost_full;

  logic div1_rsqueue_actually_empty;

  logic fl_rn_valid0;  // Input into free list, set when trying to pop value from free list
  logic fl_rn_valid1;
  logic [PADDR_WIDTH-1:0] fl_rn_paddr0;  // output from free list, paddr for rename to use
  logic [PADDR_WIDTH-1:0] fl_rn_paddr1;
  
  // Writeback signals
  logic [ROB_ADDR_WIDTH-1:0] wb_rob_index0, wb_rob_index1, wb_rob_index2, wb_rob_index3, wb_rob_index4, wb_rob_index5;
  logic wb_rob_status0, wb_rob_status1, wb_rob_status2, wb_rob_status3, wb_rob_status4, wb_rob_status5;
  logic [PADDR_WIDTH-1:0] wb_rn_paddr0, wb_rn_paddr1, wb_rn_paddr2, wb_rn_paddr3, wb_rn_paddr4, wb_rn_paddr5;
  logic [31:0] wb_rn_data0, wb_rn_data1, wb_rn_data2, wb_rn_data3, wb_rn_data4, wb_rn_data5;

  // WB/ROB signals
  logic [ROB_ADDR_WIDTH-1:0] rn_rob_index0;    // Index used in ROB, need to send propagate from rename down for later use
  logic [ROB_ADDR_WIDTH-1:0] rn_rob_index1;    // Index used in ROB, need to send propagate from rename down for later use
  logic commit_rob_status0;  // Use comb logic to determine if should be high (look at head data)
  logic commit_rob_status1;
  rob_type commit_rob_output0;  // Head of ROB
  rob_type commit_rob_output1;

  logic found_branch_mispredict;
  logic branch_mispredict;
  logic [63:0] branch_taken_order;
  logic [31:0] branch_taken_pc;

  // Commit signals
  logic comm_rrat_valid0;
  logic comm_rrat_valid1;
  logic [PADDR_WIDTH-1:0] comm_rrat_pdest0;
  logic [PADDR_WIDTH-1:0] comm_rrat_pdest1;
  logic [4:0] comm_rrat_rd0;
  logic [4:0] comm_rrat_rd1;
  logic rrat_fl_valid0;
  logic rrat_fl_valid1;
  logic [PADDR_WIDTH-1:0] rrat_fl_paddr0;
  logic [PADDR_WIDTH-1:0] rrat_fl_paddr1;
  logic found_cbt_reg;

  logic fl_almost_empty;

  assign dfp_resp = '0;

  // Reservation Stations wires for Issue
  // ALU1
  logic                                    alu1_rsqueue_we0;
  logic [ALU1_RES_Q_WIDTH-1:0]             alu1_rsqueue_wdata0;
  logic                                    alu1_rsqueue_we1;
  logic [ALU1_RES_Q_WIDTH-1:0]             alu1_rsqueue_wdata1;
  logic                                    alu1_rsqueue_re0;
  logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] alu1_rsqueue_read_index0;
  logic [ALU1_RES_Q_WIDTH-1:0]             alu1_rsqueue_rdata0;
  logic                                    alu1_rsqueue_re1;
  logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] alu1_rsqueue_read_index1;
  logic [ALU1_RES_Q_WIDTH-1:0]             alu1_rsqueue_rdata1;
  logic                                    alu1_rsqueue_full;
  logic                                    alu1_rsqueue_almost_full;
  logic                                    alu1_rsqueue_empty;
  // MUL1
  logic                         mul1_rsqueue_we0;
  logic [MUL1_RES_Q_WIDTH-1:0]  mul1_rsqueue_wdata0;
  logic                         mul1_rsqueue_we1;
  logic [MUL1_RES_Q_WIDTH-1:0]  mul1_rsqueue_wdata1;
  logic                         mul1_rsqueue_re;
  logic [$clog2(MUL1_RES_Q_DEPTH) - 1 : 0] mul1_rsqueue_read_index;
  logic [MUL1_RES_Q_WIDTH-1:0]  mul1_rsqueue_rdata;
  logic                         mul1_rsqueue_full;
  logic                         mul1_rsqueue_almost_full;
  logic                         mul1_rsqueue_empty;
  // DIV1
  logic                         div1_rsqueue_we0;
  logic [DIV1_RES_Q_WIDTH-1:0]  div1_rsqueue_wdata0;
  logic                         div1_rsqueue_we1;
  logic [DIV1_RES_Q_WIDTH-1:0]  div1_rsqueue_wdata1;
  logic                         div1_rsqueue_re;
  logic [$clog2(DIV1_RES_Q_DEPTH) - 1 : 0] div1_rsqueue_read_index;
  logic [DIV1_RES_Q_WIDTH-1:0]  div1_rsqueue_rdata;
  logic                         div1_rsqueue_full;
  logic                         div1_rsqueue_almost_full;
  logic                         div1_rsqueue_empty;
  // BR1
  logic                         br1_rsqueue_we0;
  logic [BR1_RES_Q_WIDTH-1:0]   br1_rsqueue_wdata0;
  logic                         br1_rsqueue_we1;
  logic [BR1_RES_Q_WIDTH-1:0]   br1_rsqueue_wdata1;
  logic                         br1_rsqueue_re;
  logic [$clog2(BR1_RES_Q_DEPTH) - 1 : 0] br1_rsqueue_read_index;
  logic [BR1_RES_Q_WIDTH-1:0]   br1_rsqueue_rdata;
  logic                         br1_rsqueue_full;
  logic                         br1_rsqueue_almost_full;
  logic                         br1_rsqueue_empty;
  // MEM1
  logic                         mem1_rsqueue_we0;
  logic [MEM1_RES_Q_WIDTH-1:0]  mem1_rsqueue_wdata0;
  logic                         mem1_rsqueue_we1;
  logic [MEM1_RES_Q_WIDTH-1:0]  mem1_rsqueue_wdata1;
  logic                         mem1_rsqueue_re;
  logic [MEM1_RES_Q_WIDTH-1:0]  mem1_rsqueue_rdata;
  logic                         mem1_rsqueue_full;
  logic                         mem1_rsqueue_almost_full;
  logic                         mem1_rsqueue_empty;

  //EXECUTE
  logic [1:0] alu1_rsqueue_ready_output[ALU1_RES_Q_DEPTH];
  logic [1:0] mul1_rsqueue_ready_output[BR1_RES_Q_DEPTH];
  logic [1:0] div1_rsqueue_ready_output[BR1_RES_Q_DEPTH];
  logic [1:0] br1_rsqueue_ready_output [BR1_RES_Q_DEPTH];

  logic alu1_rsqueue_valid_outputs[ALU1_RES_Q_DEPTH];
  logic mul1_rsqueue_valid_outputs[BR1_RES_Q_DEPTH];
  logic div1_rsqueue_valid_outputs[BR1_RES_Q_DEPTH];
  logic br1_rsqueue_valid_outputs [BR1_RES_Q_DEPTH];

  // WB

  logic [4:0] wb_rn_rd0;
  logic [4:0] wb_rn_rd1, wb_rn_rd2, wb_rn_rd3, wb_rn_rd4, wb_rn_rd5;
  logic wb_rn_status0, wb_rn_status2, wb_rn_status3, wb_rn_status4, wb_rn_status5;
  logic wb_rn_status1;

  logic i_queue_stall;
  assign i_queue_stall = (!fl_rn_stall) && (!rob_rn_stall) && (!issue_stall) && (!rob_almost_full);
  // CHECK DMEM_WRITE
  assign decode_stall = instruction_queue_empty || issue_stall || rob_rn_stall || fl_rn_stall || rob_almost_full || fl_almost_empty;


  logic  committing_dmem_write;

  logic  sent_store_to_wb;

  logic store_in_progress;
  logic store_in_progress_flopped;

  logic commit_store;

  logic dcache_is_holding;

  logic dcache_started_holding;

  logic current_prediction;
  logic requesting_prediction;

  logic        spec_push;
  logic [31:0] spec_push_addr;
  logic        spec_pop;
  logic [31:0] spec_pop_addr;
  logic        spec_empty;
  logic        spec_full;

  logic        arch_push;
  logic [31:0] arch_push_addr;
  logic        arch_pop;
  logic        arch_empty;
  logic        arch_full;

  logic ras_mispredict;

  logic [31:0] predicted_jump_target;
  // logic [4:0]  raddr_predict;
  // logic [5:0] paddr_predict;

  cache_with_serdes cache(.*);

  always_ff @(posedge clk) begin
    if(rst) begin
      commit_store <= 1'b0;
    end
    else if(committing_dmem_write && !commit_store) begin
      commit_store <= 1'b1;
    end
    else if(commit_store && dmem_resp) begin
      commit_store <= 1'b0;
    end
  end

  // always_comb begin
  //   if(rst) begin
  //     pc_next = pc;
  //   end
  //   else begin
  //     if(instr1_valid) begin
  //       pc_next = pc + 'd8;
  //     end
  //     else begin
  //       pc_next = pc + 'd4;
  //     end
  //   end
  // end

  always_ff @(posedge clk) begin
    if(rst)
      pc <= 32'haaaaa000;
    else
      pc <= pc_next;
  end

  always_comb begin
    if(rst)
      pc_next = pc;
    else if(branch_mispredict) begin
      pc_next = branch_taken_pc;
    end
    else if(!cache_mem_stall && !fetch_stall && instr0_valid) begin
      if(jal_detected)
        pc_next = jal_new_pc;
      else if(instr1_valid) begin
        pc_next = pc +32'd8;
      end
      else
        pc_next = pc + 32'd4;
    end
    else 
      pc_next = pc;
  end

  always_ff @(posedge clk) begin
    if(rst) begin
      branch_mispredict <= '0;
      branch_taken_pc <= '0;
      branch_taken_order <= '0;
    end
    else begin
      branch_mispredict <= found_branch_mispredict;
      if(found_cbt_reg == 1'b1) begin
        branch_taken_pc <= commit_rob_output1.pc_next;
        branch_taken_order <= commit_rob_output1.order + 1;
      end
      else begin
        branch_taken_pc <= commit_rob_output0.pc_next;
        branch_taken_order <= commit_rob_output0.order + 1;
      end
    end
  end

  always_ff @(posedge clk) begin
    if (rst) begin
      //pc    <= 32'haaaaa000;
      id_rn_reg0 <= '0;
      id_rn_reg1 <= '0;
      alu1_wb_out0 <= '0;
      alu1_wb_out1 <= '0;
      mul1_wb_out <= '0;
      div1_wb_out <= '0;
      br1_wb_out <= '0;
      mem1_wb_out <= '0;
      rn_is_reg0 <= '0;
      rn_is_reg1 <= '0;
      order <= '0;
    end
    else if(branch_mispredict) begin
      id_rn_reg0 <= '0;
      id_rn_reg1 <= '0;
      alu1_wb_out0 <= '0;
      alu1_wb_out1 <= '0;
      mul1_wb_out <= '0;
      div1_wb_out <= '0;
      br1_wb_out <= '0;
      mem1_wb_out <= '0;
      rn_is_reg0 <= '0;
      rn_is_reg1 <= '0;
      order <= branch_taken_order;
      //pc <= branch_taken_pc;
    end
    else begin
      if(rob_rn_stall || fl_rn_stall || rob_almost_full || fl_almost_empty) begin
        id_rn_reg0 <= id_rn_reg0;
      end
      else if(issue_stall) begin
        id_rn_reg0 <= id_rn_reg0;
      end
      else begin
      id_rn_reg0 <= id_rn_reg_next0;
      end
      if(rob_almost_full || fl_almost_empty || rob_rn_stall || fl_rn_stall ) begin
        id_rn_reg1 <= id_rn_reg1;
      end
      else if(issue_stall) begin
        id_rn_reg1 <= id_rn_reg1;
      end
      else begin
      id_rn_reg1 <= id_rn_reg_next1;
      end
      alu1_wb_out0 <= alu1_wb_out0_next;
      alu1_wb_out1 <= alu1_wb_out1_next;
      mul1_wb_out <= mul1_wb_out_next;
      div1_wb_out <= div1_wb_out_next;
      br1_wb_out <= br1_wb_out_next;
      mem1_wb_out <= mem1_wb_out_next;
      if(issue_stall) begin
        rn_is_reg0 <= rn_is_reg0;
        rn_is_reg1 <= rn_is_reg1;
        if(wb_rn_status0 && wb_rn_paddr0 == rn_is_reg0.paddr1) begin
          rn_is_reg0.paddr1_ready <= 1'b1;
        end
        if(wb_rn_status0 && wb_rn_paddr0 == rn_is_reg0.paddr2) begin
          rn_is_reg0.paddr2_ready <= 1'b1;
        end
        if(wb_rn_status0 && wb_rn_paddr0 == rn_is_reg1.paddr1) begin
          rn_is_reg1.paddr1_ready <= 1'b1;
        end
        if(wb_rn_status0 && wb_rn_paddr0 == rn_is_reg1.paddr2) begin
          rn_is_reg1.paddr2_ready <= 1'b1;
        end

        if(wb_rn_status1 && wb_rn_paddr1 == rn_is_reg0.paddr1) begin
          rn_is_reg0.paddr1_ready <= 1'b1;
        end
        if(wb_rn_status1 && wb_rn_paddr1 == rn_is_reg0.paddr2) begin
          rn_is_reg0.paddr2_ready <= 1'b1;
        end
        if(wb_rn_status1 && wb_rn_paddr1 == rn_is_reg1.paddr1) begin
          rn_is_reg1.paddr1_ready <= 1'b1;
        end
        if(wb_rn_status1 && wb_rn_paddr1 == rn_is_reg1.paddr2) begin
          rn_is_reg1.paddr2_ready <= 1'b1;
        end

        if(wb_rn_status2 && wb_rn_paddr2 == rn_is_reg0.paddr1) begin
          rn_is_reg0.paddr1_ready <= 1'b1;
        end
        if(wb_rn_status2 && wb_rn_paddr2 == rn_is_reg0.paddr2) begin
          rn_is_reg0.paddr2_ready <= 1'b1;
        end
        if(wb_rn_status2 && wb_rn_paddr2 == rn_is_reg1.paddr1) begin
          rn_is_reg1.paddr1_ready <= 1'b1;
        end
        if(wb_rn_status2 && wb_rn_paddr2 == rn_is_reg1.paddr2) begin
          rn_is_reg1.paddr2_ready <= 1'b1;
        end

        if(wb_rn_status3 && wb_rn_paddr3 == rn_is_reg0.paddr1) begin
          rn_is_reg0.paddr1_ready <= 1'b1;
        end
        if(wb_rn_status3 && wb_rn_paddr3 == rn_is_reg0.paddr2) begin
          rn_is_reg0.paddr2_ready <= 1'b1;
        end
        if(wb_rn_status3 && wb_rn_paddr3 == rn_is_reg1.paddr1) begin
          rn_is_reg1.paddr1_ready <= 1'b1;
        end
        if(wb_rn_status3 && wb_rn_paddr3 == rn_is_reg1.paddr2) begin
          rn_is_reg1.paddr2_ready <= 1'b1;
        end

        if(wb_rn_status4 && wb_rn_paddr4 == rn_is_reg0.paddr1) begin
          rn_is_reg0.paddr1_ready <= 1'b1;
        end
        if(wb_rn_status4 && wb_rn_paddr4 == rn_is_reg0.paddr2) begin
          rn_is_reg0.paddr2_ready <= 1'b1;
        end
        if(wb_rn_status4 && wb_rn_paddr4 == rn_is_reg1.paddr1) begin
          rn_is_reg1.paddr1_ready <= 1'b1;
        end
        if(wb_rn_status4 && wb_rn_paddr4 == rn_is_reg1.paddr2) begin
          rn_is_reg1.paddr2_ready <= 1'b1;
        end

        if(wb_rn_status5 && wb_rn_paddr5 == rn_is_reg0.paddr1) begin
          rn_is_reg0.paddr1_ready <= 1'b1;
        end
        if(wb_rn_status5 && wb_rn_paddr5 == rn_is_reg0.paddr2) begin
          rn_is_reg0.paddr2_ready <= 1'b1;
        end
        if(wb_rn_status5 && wb_rn_paddr5 == rn_is_reg1.paddr1) begin
          rn_is_reg1.paddr1_ready <= 1'b1;
        end
        if(wb_rn_status5 && wb_rn_paddr5 == rn_is_reg1.paddr2) begin
          rn_is_reg1.paddr2_ready <= 1'b1;
        end
      end 
      else begin
      rn_is_reg0 <= rn_is_reg_next0;
      rn_is_reg1 <= rn_is_reg_next1;
      end
    if(cache_mem_stall || fetch_stall || !instr0_valid) begin
      //pc <= pc;
    end
      else begin
        if(jal_detected) begin
          //pc <= jal_new_pc;
        end
        else begin
          //pc <= pc_next;
        end
        if(instr1_valid) begin
          order <= order + 'd2;
        end
        else begin
          order <= order + 'd1;
        end
      end
    end
  end

  logic fetch_almost_full;

  gshare_ff bimodal_branch_predictor(
    .clk                (clk),
    .rst                (rst),

    .branch_resolved    (commit_rob_status0 && commit_rob_output0.opcode == op_br),
    .resolution_result  (commit_rob_output0.br_result),
    .resolution_pc      (commit_rob_output0.pc),

    .current_pc         (pc),
    .current_prediction (current_prediction),

    .requesting_prediction(requesting_prediction),
    .branch_mispredict(branch_mispredict)
  );

  // bimodal_predictor bimodal_branch_predictor(
  //   .clk                (clk),
  //   .rst                (rst),

  //   .branch_resolved    (commit_rob_status0 && commit_rob_output0.opcode == op_br),
  //   .resolution_result  (commit_rob_output0.br_result),
  //   .resolution_pc      (commit_rob_output0.pc),

  //   .current_pc         (pc),
  //   .current_prediction (current_prediction)
  // );

  // bimodal_sram bimodal_branch_predictor(
  //   .clk                (clk),
  //   .rst                (rst),

  //   .branch_resolved    (commit_rob_status0 && commit_rob_output0.opcode == op_br),
  //   .resolution_result  (commit_rob_output0.br_result),
  //   .resolution_pc      (commit_rob_output0.pc),

  //   .current_pc         (pc_next),
  //   .current_prediction (current_prediction)
  // );

  RAS #(
    .DEPTH(16)
  ) return_addr_stack (
    .clk        (clk),
    .rst        (rst),

    .spec_push      (spec_push),
    .spec_push_addr (spec_push_addr),
    .spec_pop       (spec_pop),
    .spec_pop_addr  (spec_pop_addr),
    .spec_empty     (spec_empty),
    .spec_full      (spec_full),

    .arch_push      (arch_push),
    // .arch_push_addr (arch_push_addr),
    .arch_pop       (arch_pop),
    .arch_empty     (arch_empty),
    .arch_full      (arch_full),

    .ras_mispredict(ras_mispredict)
  );

  fetch fetch(
    //inputs
    .clk(clk),
    .rst(rst),
    .ufp_line(inst_line),
    .ufp_resp(inst_resp),
    .fetch_stall(fetch_stall),
    .pc(pc),
    // .pc_next(pc_next),
    .order(order),
    .inst_addr_latch(inst_addr_latch),
    .jal_detected(jal_detected),
    .jal_new_pc(jal_new_pc),
    .almost_full(fetch_almost_full),
    // .ufp_rdata(inst_rdata),
    .current_prediction(current_prediction),
    // .raddr_predict(raddr_predict),
    // .register_predicted_jump_target(predicted_jump_target),
    
    // outputs
    .ufp_read(inst_read),
    .ufp_addr(inst_addr),
    .i_queue_input0(i_queue_input0),
    .instr0_valid(instr0_valid),
    .i_queue_input1(i_queue_input1),
    .instr1_valid(instr1_valid),
    .cache_mem_stall(cache_mem_stall),
    .branch_mispredict(branch_mispredict),

    .icache_ready   (icache_ready),

    .requesting_prediction(requesting_prediction),
    .last_inst(last_inst),

    .spec_push      (spec_push),
    .spec_push_addr (spec_push_addr),
    .spec_pop       (spec_pop),
    .spec_pop_addr  (spec_pop_addr),
    .spec_empty     (spec_empty),
    .spec_full      (spec_full)
  );

  logic i_queue_almost_empty;

  buffer_queue #(.WIDTH($bits(i_queue_t))) instruction_queue(
    .clk(clk),
    .rst(rst),
    .we0(instr0_valid),
    .wdata0(i_queue_input0),
    .we1(instr1_valid),
    .wdata1(i_queue_input1),
    .re0(i_queue_stall),
    .re1(i_queue_stall && !i_queue_almost_empty),
    .rdata0(i_queue_output0),
    .rdata1(i_queue_output1),
    .full(fetch_stall),
    .almost_full(fetch_almost_full),
    .empty(instruction_queue_empty),
    .almost_empty(i_queue_almost_empty),
    .branch_mispredict(branch_mispredict),
    .last_inst(last_inst)
  );

  decode decode(
    .i_queue_output0(i_queue_output0),
    .i_queue_output1(i_queue_output1),
    .decode_stall(decode_stall),
    .i_queue_almost_empty(i_queue_almost_empty),
    .decode_reg0(id_rn_reg_next0),
    .decode_reg1(id_rn_reg_next1)
  );

  logic [4:0] rn_rat_rs1_s0, rn_rat_rs2_s0;
  logic [4:0] rn_rat_rs1_s1, rn_rat_rs2_s1;
  logic [PADDR_WIDTH-1:0] rn_rat_prd_s0;
  logic [PADDR_WIDTH-1:0] rn_rat_prd_s1;
  logic [4:0] rn_rat_rd_s0;
  logic [4:0] rn_rat_rd_s1;
  logic rn_RAT_we0;
  logic rn_RAT_we1;
  logic [PADDR_WIDTH-1:0] rn_rat_pr1_s0, rn_rat_pr2_s0;
  logic [PADDR_WIDTH-1:0] rn_rat_pr1_s1, rn_rat_pr2_s1;
  logic rn_rat_pr1_r0, rn_rat_pr2_r0;
  logic rn_rat_pr1_r1, rn_rat_pr2_r1;


  rename rename(
    .decode_reg0(id_rn_reg0),
    .decode_reg1(id_rn_reg1),
    .free_reg0(fl_rn_paddr0), // from free list
    .free_reg1(fl_rn_paddr1),
    .rob_rn_stall(rob_rn_stall),  // stall signals
    .fl_rn_stall(fl_rn_stall),
    .issue_stall(issue_stall),
    .fl_almost_empty(fl_almost_empty),
    .rob_almost_full(rob_almost_full),
    .re0(fl_rn_valid0), // to free list
    .re1(fl_rn_valid1),
    .rs1_s0(rn_rat_rs1_s0), // to rat
    .rs2_s0(rn_rat_rs2_s0), // to rat
    .rd_s0(rn_rat_rd_s0),
    .prd_s0(rn_rat_prd_s0),
    .RAT_we0(rn_RAT_we0), // to rat,
    .pr1_s0(rn_rat_pr1_s0), // from rat
    .pr2_s0(rn_rat_pr2_s0), // from rat
    .pr1_r0(rn_rat_pr1_r0),
    .pr2_r0(rn_rat_pr2_r0),

    .rs1_s1(rn_rat_rs1_s1), // to rat
    .rs2_s1(rn_rat_rs2_s1), // to rat
    .rd_s1(rn_rat_rd_s1),
    .prd_s1(rn_rat_prd_s1),
    .RAT_we1(rn_RAT_we1), // to rat,
    .pr1_s1(rn_rat_pr1_s1), // from rat
    .pr2_s1(rn_rat_pr2_s1), // from rat
    .pr1_r1(rn_rat_pr1_r1),
    .pr2_r1(rn_rat_pr2_r1),
    .rename_reg0(rn_is_reg_next0), // to dispatch
    .rob_wenable0(rn_rob_status0),        // To ROB
    .rename_reg1(rn_is_reg_next1), // to dispatch
    .rob_wenable1(rn_rob_status1),        // To ROB
    .rob_wdata0(rn_rob_input0),
    .rob_wdata1(rn_rob_input1),
    .rn_rob_index0(rn_rob_index0),
    .rn_rob_index1(rn_rob_index1),
    .ex_wb_status0(wb_rn_status0),
    .ex_wb_paddr0(wb_rn_paddr0),
    .ex_wb_status1(wb_rn_status1),
    .ex_wb_paddr1(wb_rn_paddr1),
    .ex_wb_status2(wb_rn_status2),
    .ex_wb_paddr2(wb_rn_paddr2),
    .ex_wb_status3(wb_rn_status3),
    .ex_wb_paddr3(wb_rn_paddr3),
    .ex_wb_status4(wb_rn_status4),
    .ex_wb_paddr4(wb_rn_paddr4),
    .ex_wb_status5(wb_rn_status5),
    .ex_wb_paddr5(wb_rn_paddr5)
  );


  RAT #(.NUM_P_REG(NUM_PHYS_REGS)) RAT (
    .rst(rst),
    .clk(clk),
    .rename_we0(rn_RAT_we0),
    .rename_we1(rn_RAT_we1),
    .wb_we0(wb_rn_status0),
    .wb_we1(wb_rn_status1),
    .wb_we2(wb_rn_status2),
    .wb_we3(wb_rn_status3),
    .wb_we4(wb_rn_status4),
    .wb_we5(wb_rn_status5),
    .pr1_r0(rn_rat_pr1_r0),
    .pr2_r0(rn_rat_pr2_r0),
    .pr1_r1(rn_rat_pr1_r1),
    .pr2_r1(rn_rat_pr2_r1),
    .wb_rd_s0(wb_rn_rd0),   // should be wb_rn_rd, need to add
    .wb_prd_s0(wb_rn_paddr0),
    .wb_rd_s1(wb_rn_rd1),   // should be wb_rn_rd, need to add
    .wb_prd_s1(wb_rn_paddr1),
    .wb_rd_s2(wb_rn_rd2),   // should be wb_rn_rd, need to add
    .wb_prd_s2(wb_rn_paddr2),
    .wb_rd_s3(wb_rn_rd3),   // should be wb_rn_rd, need to add
    .wb_prd_s3(wb_rn_paddr3),
    .wb_rd_s4(wb_rn_rd4),   // should be wb_rn_rd, need to add
    .wb_prd_s4(wb_rn_paddr4),
    .wb_rd_s5(wb_rn_rd5),   // should be wb_rn_rd, need to add
    .wb_prd_s5(wb_rn_paddr5),
    .rs1_s0(rn_rat_rs1_s0),
    .rs2_s0(rn_rat_rs2_s0),
    .rd_s0(rn_rat_rd_s0),
    .prd_s0(rn_rat_prd_s0),
    .pr1_s0(rn_rat_pr1_s0),
    .pr2_s0(rn_rat_pr2_s0),
    .rs1_s1(rn_rat_rs1_s1),
    .rs2_s1(rn_rat_rs2_s1),
    .rd_s1(rn_rat_rd_s1),
    .prd_s1(rn_rat_prd_s1),
    .pr1_s1(rn_rat_pr1_s1),
    .pr2_s1(rn_rat_pr2_s1),
    .rrat_data(rrat_data),
    .branch_mispredict(branch_mispredict)

    // .raddr_predict('0),
    // .paddr_predict(paddr_predict)
  );

  logic [31:0] pdata1 [6];  
  logic [31:0] pdata2 [6];  
  logic [PADDR_WIDTH-1:0] paddr1[6];
  logic [PADDR_WIDTH-1:0] paddr2[6];

  logic [PADDR_WIDTH-1:0] alu1_paddr1_0;
  logic [PADDR_WIDTH-1:0] alu1_paddr2_0;
  logic [PADDR_WIDTH-1:0] alu1_paddr1_1;
  logic [PADDR_WIDTH-1:0] alu1_paddr2_1;
  logic [PADDR_WIDTH-1:0] mul1_paddr1;
  logic [PADDR_WIDTH-1:0] mul1_paddr2;
  logic [PADDR_WIDTH-1:0] div1_paddr1;
  logic [PADDR_WIDTH-1:0] div1_paddr2;
  logic [PADDR_WIDTH-1:0] br1_paddr1;
  logic [PADDR_WIDTH-1:0] br1_paddr2;
  logic [PADDR_WIDTH-1:0] mem1_paddr1;
  logic [PADDR_WIDTH-1:0] mem1_paddr2;

  logic [31:0]  br1_pdata1;
  logic [31:0]  br1_pdata2;
  logic [31:0]  div1_pdata1;
  logic [31:0]  div1_pdata2;
  logic [31:0]  mul1_pdata1;
  logic [31:0]  mul1_pdata2;
  logic [31:0]  alu1_pdata1_0;
  logic [31:0]  alu1_pdata2_0;
  logic [31:0]  alu1_pdata1_1;
  logic [31:0]  alu1_pdata2_1;
  logic [31:0]  mem1_pdata1;
  logic [31:0]  mem1_pdata2;
  // logic br1_writeback_busy;
  // logic div1_writeback_busy;
  // logic mul1_writeback_busy;
  // logic alu1_writeback_busy0;
  // logic alu1_writeback_busy1;
  // logic mem1_writeback_busy;

  logic wb_branch_taken;

  assign alu1_pdata1_0 = pdata1[0];
  assign alu1_pdata2_0 = pdata2[0];
  assign mul1_pdata1 = pdata1[1];
  assign mul1_pdata2 = pdata2[1];
  assign div1_pdata1 = pdata1[2];
  assign div1_pdata2 = pdata2[2];
  assign br1_pdata1  = pdata1[3];
  assign br1_pdata2  = pdata2[3];
  assign mem1_pdata1 = pdata1[4];
  assign mem1_pdata2 = pdata2[4]; 
  assign alu1_pdata1_1 = pdata1[5];
  assign alu1_pdata2_1 = pdata2[5];

  assign paddr1[0] = alu1_paddr1_0;
  assign paddr2[0] = alu1_paddr2_0;
  assign paddr1[1] = mul1_paddr1;
  assign paddr2[1] = mul1_paddr2;
  assign paddr1[2] = div1_paddr1;
  assign paddr2[2] = div1_paddr2;
  assign paddr1[3] = br1_paddr1;
  assign paddr2[3] = br1_paddr2;
  assign paddr1[4] = mem1_paddr1;
  assign paddr2[4] = mem1_paddr2;
  assign paddr1[5] = alu1_paddr1_1;
  assign paddr2[5] = alu1_paddr2_1;

  PRF #(
    .NUM_EXEC_UNITS(6),
    .FILE_SIZE(NUM_PHYS_REGS)
  ) PRF (   
    .rst(rst),
    .clk(clk),
    .paddr1(paddr1),
    .paddr2(paddr2),
    .pdata1(pdata1),
    .pdata2(pdata2),
    .we0(wb_rn_status0),
    .waddr0(wb_rn_paddr0),
    .wdata0(wb_rn_data0),
    .we1(wb_rn_status1),
    .waddr1(wb_rn_paddr1),
    .wdata1(wb_rn_data1),
    .we2(wb_rn_status2),
    .waddr2(wb_rn_paddr2),
    .wdata2(wb_rn_data2),
    .we3(wb_rn_status3),
    .waddr3(wb_rn_paddr3),
    .wdata3(wb_rn_data3),
    .we4(wb_rn_status4),
    .waddr4(wb_rn_paddr4),
    .wdata4(wb_rn_data4),
    .we5(wb_rn_status5),
    .waddr5(wb_rn_paddr5),
    .wdata5(wb_rn_data5)

    // .paddr_predict(paddr_predict),
    // .predicted_jump_target(predicted_jump_target)
);

  //=========================================================================
  //        IN-ORDER ---> OUT_OF_ORDER
  //=========================================================================
  issue issue(
    .rn_is_in0           (rn_is_reg0),
    .rn_is_in1           (rn_is_reg1),

    .alu1_rsqueue_we0    (alu1_rsqueue_we0),
    .alu1_rsqueue_wdata0 (alu1_rsqueue_wdata0),
    .alu1_rsqueue_full  (alu1_rsqueue_full),
    .alu1_rsqueue_we1    (alu1_rsqueue_we1),
    .alu1_rsqueue_wdata1 (alu1_rsqueue_wdata1),
    .alu1_rsqueue_almost_full  (alu1_rsqueue_almost_full),

    .mul1_rsqueue_we0    (mul1_rsqueue_we0),
    .mul1_rsqueue_wdata0 (mul1_rsqueue_wdata0),
    .mul1_rsqueue_full  (mul1_rsqueue_full),

    .mul1_rsqueue_we1    (mul1_rsqueue_we1),
    .mul1_rsqueue_wdata1 (mul1_rsqueue_wdata1),
    .mul1_rsqueue_almost_full  (mul1_rsqueue_almost_full),

    .div1_rsqueue_we0    (div1_rsqueue_we0),
    .div1_rsqueue_wdata0 (div1_rsqueue_wdata0),
    .div1_rsqueue_full  (div1_rsqueue_full),
    .div1_rsqueue_we1    (div1_rsqueue_we1),
    .div1_rsqueue_wdata1 (div1_rsqueue_wdata1),
    .div1_rsqueue_almost_full  (div1_rsqueue_almost_full),

    .br1_rsqueue_we0     (br1_rsqueue_we0),
    .br1_rsqueue_wdata0  (br1_rsqueue_wdata0),
    .br1_rsqueue_full   (br1_rsqueue_full),
    .br1_rsqueue_we1     (br1_rsqueue_we1),
    .br1_rsqueue_wdata1  (br1_rsqueue_wdata1),
    .br1_rsqueue_almost_full   (br1_rsqueue_almost_full),

    .mem1_rsqueue_we0    (mem1_rsqueue_we0),
    .mem1_rsqueue_wdata0 (mem1_rsqueue_wdata0),
    .mem1_rsqueue_full  (mem1_rsqueue_full),
    .mem1_rsqueue_we1    (mem1_rsqueue_we1),
    .mem1_rsqueue_wdata1 (mem1_rsqueue_wdata1),
    .mem1_rsqueue_almost_full  (mem1_rsqueue_almost_full),

    .issue_stall        (issue_stall),
    .wb_rn_status0(wb_rn_status0),
    .wb_rn_paddr0(wb_rn_paddr0),
    .wb_rn_status1(wb_rn_status1),
    .wb_rn_paddr1(wb_rn_paddr1),
    .wb_rn_status2(wb_rn_status2),
    .wb_rn_paddr2(wb_rn_paddr2),
    .wb_rn_status3(wb_rn_status3),
    .wb_rn_paddr3(wb_rn_paddr3),
    .wb_rn_status4(wb_rn_status4),
    .wb_rn_paddr4(wb_rn_paddr4),
    .wb_rn_status5(wb_rn_status5),
    .wb_rn_paddr5(wb_rn_paddr5)
  );

  // for lint

  // Let 0 = alu1, 1 = mul1, 2 = div1, 3 = br1

  // assign br1_writeback_busy = stall_branch;
  // assign div1_writeback_busy = stall_div;
  // assign mul1_writeback_busy = stall_mul;    // Mul can always move to writeback when finished
  // assign alu1_writeback_busy0 = stall_alu0;
  // assign alu1_writeback_busy1 = stall_alu1;
  // assign mem1_writeback_busy = stall_mem;

  execute execute(
    .clk                       (clk),
    .rst                       (rst),

    .alu1_rsqueue_re0           (alu1_rsqueue_re0),
    .alu1_rsqueue_read_index0   (alu1_rsqueue_read_index0),
    .alu1_rsqueue_rdata0        (alu1_rsqueue_rdata0),
    .alu1_rsqueue_re1           (alu1_rsqueue_re1),
    .alu1_rsqueue_read_index1   (alu1_rsqueue_read_index1),
    .alu1_rsqueue_rdata1        (alu1_rsqueue_rdata1),
    .alu1_rsqueue_empty        (alu1_rsqueue_empty),
    .alu1_rsqueue_ready_input  (alu1_rsqueue_ready_output),
    .alu1_rsqueue_valid_inputs (alu1_rsqueue_valid_outputs),

    .alu1_pdata1_0(alu1_pdata1_0),
    .alu1_pdata2_0(alu1_pdata2_0),
    .alu1_pdata1_1(alu1_pdata1_1),
    .alu1_pdata2_1(alu1_pdata2_1),
    .alu1_writeback_busy0(1'b0),

    .alu1_paddr1_0(alu1_paddr1_0),
    .alu1_paddr2_0(alu1_paddr2_0),  
    .alu1_paddr1_1(alu1_paddr1_1),
    .alu1_paddr2_1(alu1_paddr2_1),   
    .alu1_writeback_busy1(1'b0),

    .mul1_rsqueue_re           (mul1_rsqueue_re),
    .mul1_rsqueue_read_index   (mul1_rsqueue_read_index),
    .mul1_rsqueue_rdata        (mul1_rsqueue_rdata),
    .mul1_rsqueue_empty        (mul1_rsqueue_empty),
    .mul1_rsqueue_ready_input  (mul1_rsqueue_ready_output),
    .mul1_rsqueue_valid_inputs (mul1_rsqueue_valid_outputs),

    .mul1_pdata1(mul1_pdata1),
    .mul1_pdata2(mul1_pdata2),
    .mul1_writeback_busy(1'b0),

    .mul1_paddr1(mul1_paddr1),
    .mul1_paddr2(mul1_paddr2), 

    .div1_rsqueue_re           (div1_rsqueue_re),
    .div1_rsqueue_read_index   (div1_rsqueue_read_index),
    .div1_rsqueue_rdata        (div1_rsqueue_rdata),
    .div1_rsqueue_empty        (div1_rsqueue_empty),
    .div1_rsqueue_ready_input  (div1_rsqueue_ready_output),
    .div1_rsqueue_valid_inputs (div1_rsqueue_valid_outputs),

    .div1_pdata1(div1_pdata1),
    .div1_pdata2(div1_pdata2),
    .div1_writeback_busy(1'b0),
    .div1_rsqueue_actually_empty(div1_rsqueue_actually_empty),

    .div1_paddr1(div1_paddr1),
    .div1_paddr2(div1_paddr2), 

    .br1_rsqueue_re            (br1_rsqueue_re),
    .br1_rsqueue_read_index   (br1_rsqueue_read_index),
    .br1_rsqueue_rdata         (br1_rsqueue_rdata),
    .br1_rsqueue_empty         (br1_rsqueue_empty),
    .br1_rsqueue_ready_input   (br1_rsqueue_ready_output),
    .br1_rsqueue_valid_inputs  (br1_rsqueue_valid_outputs),

    .br1_pdata1(br1_pdata1),
    .br1_pdata2(br1_pdata2),
    .br1_writeback_busy(1'b0),

    .br1_paddr1(br1_paddr1),
    .br1_paddr2(br1_paddr2), 

    .mem1_rsqueue_re      (mem1_rsqueue_re),
    .mem1_rsqueue_rdata   (mem1_rsqueue_rdata),
    .mem1_rsqueue_empty   (mem1_rsqueue_empty),

    .mem1_writeback_busy(1'b0),
    .mem1_paddr1(mem1_paddr1),
    .mem1_paddr2(mem1_paddr2),

    .mem1_pdata1(mem1_pdata1),
    .mem1_pdata2(mem1_pdata2),

    .committing_dmem_write(committing_dmem_write),
    .sent_store_to_wb     (sent_store_to_wb),
    .store_in_progress    (store_in_progress),
    .store_in_progress_flopped(store_in_progress_flopped),

    .dcache_is_holding(dcache_is_holding),
    .dcache_started_holding(dcache_started_holding),

    .alu1_wb_out0(alu1_wb_out0_next),
    .alu1_wb_out1(alu1_wb_out1_next),
    .mul1_wb_out(mul1_wb_out_next),
    .div1_wb_out(div1_wb_out_next),
    .br1_wb_out(br1_wb_out_next),
    .mem1_wb_out(mem1_wb_out_next),

    .dmem_addr(dmem_addr),
    .dmem_rmask(dmem_rmask),
    .dmem_wmask(dmem_wmask),
    .dmem_rdata(dmem_rdata),
    .dmem_wdata(dmem_wdata),
    .dmem_resp(dmem_resp),
    .dmem_raddr(dmem_raddr),

    .branch_mispredict(branch_mispredict)
  );

  alu_improved_reservation_queue #(
    .DEPTH(ALU1_RES_Q_DEPTH),
    .WIDTH(ALU1_RES_Q_WIDTH))
  alu1_reservation_queue(
    .clk           (clk),
    .rst           (rst),

    .we0            (alu1_rsqueue_we0), //Issue
    .wdata0         (alu1_rsqueue_wdata0),
    .we1            (alu1_rsqueue_we1), //Issue
    .wdata1         (alu1_rsqueue_wdata1),
    .re0            (alu1_rsqueue_re0), //Execute
    .read_index0    (alu1_rsqueue_read_index0),
    .rdata0         (alu1_rsqueue_rdata0),
    .re1            (alu1_rsqueue_re1), //Execute
    .read_index1    (alu1_rsqueue_read_index1),
    .rdata1         (alu1_rsqueue_rdata1),

    .full          (alu1_rsqueue_full), //Issue
    .almost_full          (alu1_rsqueue_almost_full), //Issue
    .not_ready     (alu1_rsqueue_empty), //Execute
    .empty(),

    .paddr_index0   (wb_rn_paddr0),  //Writeback - Needs changed
    .index_enable0  (wb_rn_status0), //Writeback - Needs changed
    .paddr_index1   (wb_rn_paddr1),  //Writeback - Needs changed
    .index_enable1  (wb_rn_status1), //Writeback - Needs changed

    .paddr_index2   (wb_rn_paddr2),  //Writeback - Needs changed
    .index_enable2  (wb_rn_status2),
    .paddr_index3   (wb_rn_paddr3),  //Writeback - Needs changed
    .index_enable3  (wb_rn_status3),
    .paddr_index4   (wb_rn_paddr4),  //Writeback - Needs changed
    .index_enable4  (wb_rn_status4),
    .paddr_index5   (wb_rn_paddr5),  //Writeback - Needs changed
    .index_enable5  (wb_rn_status5),

    .ready_output  (alu1_rsqueue_ready_output), //Execute
    .valid_signals (alu1_rsqueue_valid_outputs),
    .branch_mispredict(branch_mispredict)
  );

  improved_reservation_queue #(
    .DEPTH(MUL1_RES_Q_DEPTH),
    .WIDTH(MUL1_RES_Q_WIDTH))
  mul1_reservation_queue(
    .clk           (clk),
    .rst           (rst),

    .we0            (mul1_rsqueue_we0),
    .wdata0         (mul1_rsqueue_wdata0),
    .we1            (mul1_rsqueue_we1),
    .wdata1         (mul1_rsqueue_wdata1),
    .re            (mul1_rsqueue_re),
    .read_index    (mul1_rsqueue_read_index),
    .rdata         (mul1_rsqueue_rdata),
    .paddr_index0   (wb_rn_paddr0),  //Writeback - Needs changed
    .index_enable0  (wb_rn_status0), //Writeback - Needs changed
    .paddr_index1   (wb_rn_paddr1),  //Writeback - Needs changed
    .index_enable1  (wb_rn_status1), //Writeback - Needs changed
    .paddr_index2   (wb_rn_paddr2),  //Writeback - Needs changed
    .index_enable2  (wb_rn_status2),
    .paddr_index3   (wb_rn_paddr3),  //Writeback - Needs changed
    .index_enable3  (wb_rn_status3),
    .paddr_index4   (wb_rn_paddr4),  //Writeback - Needs changed
    .index_enable4  (wb_rn_status4),
    .paddr_index5   (wb_rn_paddr5),  //Writeback - Needs changed
    .index_enable5  (wb_rn_status5),
    .full          (mul1_rsqueue_full),
    .almost_full         (mul1_rsqueue_almost_full),
    .not_ready     (mul1_rsqueue_empty),
    .empty         (),
    .ready_output  (mul1_rsqueue_ready_output),
    .valid_signals (mul1_rsqueue_valid_outputs),
    .branch_mispredict(branch_mispredict)
  );

  improved_reservation_queue #(
    .DEPTH(DIV1_RES_Q_DEPTH),
    .WIDTH(DIV1_RES_Q_WIDTH))
  div1_reservation_queue(
    .clk           (clk),
    .rst           (rst),

    .we0            (div1_rsqueue_we0),
    .wdata0         (div1_rsqueue_wdata0),
    .we1            (div1_rsqueue_we1),
    .wdata1         (div1_rsqueue_wdata1),
    .re            (div1_rsqueue_re),
    .rdata         (div1_rsqueue_rdata),
    .read_index     (div1_rsqueue_read_index),
    .full          (div1_rsqueue_full),
    .almost_full          (div1_rsqueue_almost_full),
    .not_ready     (div1_rsqueue_empty),
    .empty         (div1_rsqueue_actually_empty),
    .ready_output  (div1_rsqueue_ready_output),
    .valid_signals (div1_rsqueue_valid_outputs),
    .paddr_index0   (wb_rn_paddr0),  //Writeback - Needs changed
    .index_enable0  (wb_rn_status0), //Writeback - Needs changed
    .paddr_index1   (wb_rn_paddr1),  //Writeback - Needs changed
    .index_enable1  (wb_rn_status1), //Writeback - Needs changed
    .paddr_index2   (wb_rn_paddr2),  //Writeback - Needs changed
    .index_enable2  (wb_rn_status2),
    .paddr_index3   (wb_rn_paddr3),  //Writeback - Needs changed
    .index_enable3  (wb_rn_status3),
    .paddr_index4   (wb_rn_paddr4),  //Writeback - Needs changed
    .index_enable4  (wb_rn_status4),
    .paddr_index5   (wb_rn_paddr5),  //Writeback - Needs changed
    .index_enable5  (wb_rn_status5),
    .branch_mispredict(branch_mispredict)
  );

  improved_reservation_queue #(
    .DEPTH(BR1_RES_Q_DEPTH),
    .WIDTH(BR1_RES_Q_WIDTH))
  br1_reservation_queue(
    .clk           (clk),
    .rst           (rst),

    .we0            (br1_rsqueue_we0),
    .wdata0         (br1_rsqueue_wdata0),
    .we1            (br1_rsqueue_we1),
    .wdata1         (br1_rsqueue_wdata1),
    .re            (br1_rsqueue_re),
    .read_index     (br1_rsqueue_read_index),
    .rdata         (br1_rsqueue_rdata),
    .full          (br1_rsqueue_full),
    .almost_full          (br1_rsqueue_almost_full),
    .not_ready     (br1_rsqueue_empty),
    .empty         (),

    .ready_output  (br1_rsqueue_ready_output),
    .valid_signals (br1_rsqueue_valid_outputs),

    .paddr_index0   (wb_rn_paddr0),  //Writeback - Needs changed
    .index_enable0  (wb_rn_status0), //Writeback - Needs changed
    .paddr_index1   (wb_rn_paddr1),  //Writeback - Needs changed
    .index_enable1  (wb_rn_status1), //Writeback - Needs changed
    .paddr_index2   (wb_rn_paddr2),  //Writeback - Needs changed
    .index_enable2  (wb_rn_status2),
    .paddr_index3   (wb_rn_paddr3),  //Writeback - Needs changed
    .index_enable3  (wb_rn_status3),
    .paddr_index4   (wb_rn_paddr4),  //Writeback - Needs changed
    .index_enable4  (wb_rn_status4),
    .paddr_index5   (wb_rn_paddr5),  //Writeback - Needs changed
    .index_enable5  (wb_rn_status5),
    .branch_mispredict(branch_mispredict)
  );

  combined_lsq #(
    .DEPTH(MEM1_RES_Q_DEPTH),
    .WIDTH(MEM1_RES_Q_WIDTH)
  ) mem1_in_order_queue(
    .clk        (clk),
    .rst        (rst),

    .we0         (mem1_rsqueue_we0),
    .wdata0      (mem1_rsqueue_wdata0),
    .we1         (mem1_rsqueue_we1),
    .wdata1      (mem1_rsqueue_wdata1),
    .re         (mem1_rsqueue_re),
    .rdata      (mem1_rsqueue_rdata),
    .full       (mem1_rsqueue_full),
    .almost_full       (mem1_rsqueue_almost_full),
    .empty      (mem1_rsqueue_empty),
    .paddr_index0(wb_rn_paddr0),
    .index_enable0(wb_rn_status0),
    .paddr_index1(wb_rn_paddr1),
    .index_enable1(wb_rn_status1),
    .paddr_index2   (wb_rn_paddr2),  //Writeback - Needs changed
    .index_enable2  (wb_rn_status2),
    .paddr_index3   (wb_rn_paddr3),  //Writeback - Needs changed
    .index_enable3  (wb_rn_status3),
    .paddr_index4   (wb_rn_paddr4),  //Writeback - Needs changed
    .index_enable4  (wb_rn_status4),
    .paddr_index5   (wb_rn_paddr5),  //Writeback - Needs changed
    .index_enable5  (wb_rn_status5),
    .branch_mispredict(branch_mispredict),
    .sent_store_to_wb (sent_store_to_wb)
  );

  //=========================================================================
  //        OUT_OF_ORDER ---> IN-ORDER 
  //=========================================================================

  // ex_wb_bus ex_wb_bus(
  //   .clk(clk),
  //   .rst(rst),
  //   .branch_mispredict(branch_mispredict),
  //   .mul1_wb_out(mul1_wb_out),
  //   .br1_wb_out(br1_wb_out),
  //   .div1_wb_out(div1_wb_out),
  //   .alu1_wb_out0(alu1_wb_out0),
  //   .mem1_wb_out(mem1_wb_out),
  //   .alu1_wb_out1(alu1_wb_out1),
  //   .stall_branch(stall_branch),
  //   .stall_div(stall_div),
  //   .stall_alu0(stall_alu0),
  //   .stall_alu1(stall_alu1),
  //   .stall_mem(stall_mem),
  //   .stall_mul(stall_mul),
  //   .ex_wb_reg_next0(ex_wb_reg_next0),
  //   .ex_wb_reg_next1(ex_wb_reg_next1),
  //   .committing_dmem_write(committing_dmem_write)
  // );

  rob_type wb_rob_data0;
  rob_type wb_rob_data1, wb_rob_data2, wb_rob_data3, wb_rob_data4, wb_rob_data5;

  writeback writeback (
    // PRF/RAT will need wb_rd paddr/data/status, reservation stations will likely need paddr (to set to ready in RS)
    .alu_wb_reg0(alu1_wb_out0),
    .alu_wb_reg1(alu1_wb_out1),
    .mem_wb_reg(mem1_wb_out),
    .mul_wb_reg(mul1_wb_out),
    .div_wb_reg(div1_wb_out),
    .br_cmp_wb_reg(br1_wb_out),
    .committing_dmem_write(committing_dmem_write),

    .wb_rob_index0(wb_rob_index0),  // Index into ROB
    .wb_rob_status0(wb_rob_status0),  // If high, then index into ROB and set status to rdy to commit
    .wb_rn_paddr0(wb_rn_paddr0), // p_addr information for wb_bus
    .wb_rn_data0(wb_rn_data0), // data information for wb_bus -> goes to prf
    .wb_rn_status0(wb_rn_status0), // indicates that wb_bus contains valid information
    .wb_rn_rd0(wb_rn_rd0),
    .wb_rob_data0(wb_rob_data0),

    .wb_rob_index1(wb_rob_index1),  // Index into ROB
    .wb_rob_status1(wb_rob_status1),  // If high, then index into ROB and set status to rdy to commit
    .wb_rn_paddr1(wb_rn_paddr1), // p_addr information for wb_bus
    .wb_rn_data1(wb_rn_data1), // data information for wb_bus -> goes to prf
    .wb_rn_status1(wb_rn_status1), // indicates that wb_bus contains valid information
    .wb_rn_rd1(wb_rn_rd1),
    .wb_rob_data1(wb_rob_data1),

    .wb_rob_index2(wb_rob_index2),  // Index into ROB
    .wb_rob_status2(wb_rob_status2),  // If high, then index into ROB and set status to rdy to commit
    .wb_rn_paddr2(wb_rn_paddr2), // p_addr information for wb_bus
    .wb_rn_data2(wb_rn_data2), // data information for wb_bus -> goes to prf
    .wb_rn_status2(wb_rn_status2), // indicates that wb_bus contains valid information
    .wb_rn_rd2(wb_rn_rd2),
    .wb_rob_data2(wb_rob_data2),

    .wb_rob_index3(wb_rob_index3),  // Index into ROB
    .wb_rob_status3(wb_rob_status3),  // If high, then index into ROB and set status to rdy to commit
    .wb_rn_paddr3(wb_rn_paddr3), // p_addr information for wb_bus
    .wb_rn_data3(wb_rn_data3), // data information for wb_bus -> goes to prf
    .wb_rn_status3(wb_rn_status3), // indicates that wb_bus contains valid information
    .wb_rn_rd3(wb_rn_rd3),
    .wb_rob_data3(wb_rob_data3),

    .wb_rob_index4(wb_rob_index4),  // Index into ROB
    .wb_rob_status4(wb_rob_status4),  // If high, then index into ROB and set status to rdy to commit
    .wb_rn_paddr4(wb_rn_paddr4), // p_addr information for wb_bus
    .wb_rn_data4(wb_rn_data4), // data information for wb_bus -> goes to prf
    .wb_rn_status4(wb_rn_status4), // indicates that wb_bus contains valid information
    .wb_rn_rd4(wb_rn_rd4),
    .wb_rob_data4(wb_rob_data4),

    .wb_rob_index5(wb_rob_index5),  // Index into ROB
    .wb_rob_status5(wb_rob_status5),  // If high, then index into ROB and set status to rdy to commit
    .wb_rn_paddr5(wb_rn_paddr5), // p_addr information for wb_bus
    .wb_rn_data5(wb_rn_data5), // data information for wb_bus -> goes to prf
    .wb_rn_status5(wb_rn_status5), // indicates that wb_bus contains valid information
    .wb_rn_rd5(wb_rn_rd5),
    .wb_rob_data5(wb_rob_data5),

    .wb_branch_taken(wb_branch_taken)
  );

  // commit_rob_status output -> check head of rob to see if ready to commit
  always_comb begin
    if(commit_rob_output0.commit == 1'b1 && !branch_mispredict && !commit_store) begin
      commit_rob_status0 = 1'b1;
    end
    else begin
      commit_rob_status0 = 1'b0;
    end

    if((commit_rob_output0.commit == 1'b1 && !found_branch_mispredict) && commit_rob_output1.opcode != op_br && commit_rob_output1.opcode != op_jal && commit_rob_output1.opcode != op_jalr && commit_rob_output0.commit == 1'b1 && commit_rob_output1.commit == 1'b1 && !branch_mispredict && !commit_store && !commit_rob_output0.br_result && !(commit_rob_output0.commit == 1'b1 && commit_rob_output0.mem_wmask != 4'b0000) && !fl_almost_full) begin
      commit_rob_status1 = 1'b1;
    end
    else begin
      commit_rob_status1 = 1'b0;
    end
  end


  indexing_buffer_queue #(.DEPTH(ROB_DEPTH), .WIDTH(ROB_WIDTH)) reorder_buffer(
    // Will need logic for index data depending on if changing status to "commit", setting branch taken/predicted, etc.
    .clk(clk),
    .rst(rst),
    .index0(wb_rob_index0),
    .index_enable0(wb_rob_status0),
    .index_data0(wb_rob_data0),  // Make localparam based on "status" field within rob_type. Fine for CP2, may need to change based on branch mispredicts in future
    .index1(wb_rob_index1),
    .index_enable1(wb_rob_status1),
    .index_data1(wb_rob_data1),
    .index2(wb_rob_index2),
    .index_enable2(wb_rob_status2),
    .index_data2(wb_rob_data2),
    .index3(wb_rob_index3),
    .index_enable3(wb_rob_status3),
    .index_data3(wb_rob_data3),
    .index4(wb_rob_index4),
    .index_enable4(wb_rob_status4),
    .index_data4(wb_rob_data4),
    .index5(wb_rob_index5),
    .index_enable5(wb_rob_status5),
    .index_data5(wb_rob_data5),
    .we0(rn_rob_status0),
    .wdata0(rn_rob_input0),
    .we1(rn_rob_status1),
    .wdata1(rn_rob_input1),
    .wptr_index(rn_rob_index0),
    .wptr_plus_index(rn_rob_index1),
    .re0(commit_rob_status0), // If head of queue is ready to commit ("status" == 1)
    .re1(commit_rob_status1),
    .rdata0(commit_rob_output0),
    .rdata1(commit_rob_output1),
    .full(rob_rn_stall),
    .almost_full(rob_almost_full),
    .wb_branch_taken(wb_branch_taken),
    .branch_mispredict(branch_mispredict),
    // ROB full = cannot allocate, stall rename
    // ROB empty doesn't matter (probably)
    .empty(),
    .almost_empty()
  );

  commit commit(
    // Send comm_rrat values to rrat for updating
    .commit_rob_output0(commit_rob_output0),
    .commit_rob_status0(commit_rob_status0),
    .comm_rrat_valid0(comm_rrat_valid0),
    .comm_rrat_pdest0(comm_rrat_pdest0),
    .comm_rrat_rd0(comm_rrat_rd0),
    .rrat_fl_valid0(rrat_fl_valid0),
    .commit_rob_output1(commit_rob_output1),
    .commit_rob_status1(commit_rob_status1),
    .comm_rrat_valid1(comm_rrat_valid1),
    .comm_rrat_pdest1(comm_rrat_pdest1),
    .comm_rrat_rd1(comm_rrat_rd1),
    .rrat_fl_valid1(rrat_fl_valid1),
    .found_branch_mispredict(found_branch_mispredict),
    .found_cbt_reg(found_cbt_reg),
    .fl_full(fl_full),
    .fl_almost_full(fl_almost_full),
    .branch_mispredict(branch_mispredict),

    .arch_push      (arch_push),
    .arch_push_addr (arch_push_addr),
    .arch_pop       (arch_pop),
    .arch_empty     (arch_empty),
    .arch_full      (arch_full),
    .ras_mispredict (ras_mispredict)
  ); 

rrat_regfile rrat(
  .clk(clk),
  .rst(rst),
  .rrat_enable0(comm_rrat_valid0),
  .rrat_enable1(comm_rrat_valid1),
  .new_paddr0(comm_rrat_pdest0),
  .new_paddr1(comm_rrat_pdest1),
  .rd0(comm_rrat_rd0),
  .rd1(comm_rrat_rd1),
  .old_paddr0(rrat_fl_paddr0),
  .old_paddr1(rrat_fl_paddr1),
  .rrat_data(rrat_data)
  );

  free_list #(.DEPTH(NUM_PHYS_REGS - 32), .WIDTH(PADDR_WIDTH))free_list(
    .clk(clk),
    .rst(rst),
    .we0(rrat_fl_valid0),
    .we1(rrat_fl_valid1),
    .wdata0(rrat_fl_paddr0),
    .wdata1(rrat_fl_paddr1),
    .re0(fl_rn_valid0),
    .rdata0(fl_rn_paddr0),
    .re1(fl_rn_valid1),
    .rdata1(fl_rn_paddr1),
    .empty(fl_rn_stall),
    .almost_empty(fl_almost_empty),
    .branch_mispredict(branch_mispredict),
    .full(fl_full),
    .almost_full(fl_almost_full)
    // Will never be trying to push to free list when full, since every committed instruction was 
    // first allocated in rename (and thus a spot in the free list was made available)
    // If empty - rename needs to wait until commit pushes entry
  );

  
// Monitor Signals

    logic           monitor0_valid;
    logic   [63:0]  monitor0_order;
    logic   [31:0]  monitor0_inst;
    logic   [4:0]   monitor0_rs1_addr;
    logic   [4:0]   monitor0_rs2_addr;
    logic   [31:0]  monitor0_rs1_rdata;
    logic   [31:0]  monitor0_rs2_rdata;
    logic           monitor0_regf_we;
    logic   [4:0]   monitor0_rd_addr;
    logic   [31:0]  monitor0_rd_wdata;
    logic   [31:0]  monitor0_pc_rdata;
    logic   [31:0]  monitor0_pc_wdata;
    logic   [31:0]  monitor0_mem_addr;
    logic   [3:0]   monitor0_mem_rmask;
    logic   [3:0]   monitor0_mem_wmask;
    logic   [31:0]  monitor0_mem_rdata;
    logic   [31:0]  monitor0_mem_wdata;

    logic           monitor1_valid;
    logic   [63:0]  monitor1_order;
    logic   [31:0]  monitor1_inst;
    logic   [4:0]   monitor1_rs1_addr;
    logic   [4:0]   monitor1_rs2_addr;
    logic   [31:0]  monitor1_rs1_rdata;
    logic   [31:0]  monitor1_rs2_rdata;
    logic           monitor1_regf_we;
    logic   [4:0]   monitor1_rd_addr;
    logic   [31:0]  monitor1_rd_wdata;
    logic   [31:0]  monitor1_pc_rdata;
    logic   [31:0]  monitor1_pc_wdata;
    logic   [31:0]  monitor1_mem_addr;
    logic   [3:0]   monitor1_mem_rmask;
    logic   [3:0]   monitor1_mem_wmask;
    logic   [31:0]  monitor1_mem_rdata;
    logic   [31:0]  monitor1_mem_wdata;

    always_comb begin
      if(commit_rob_status0) begin
        monitor0_valid     = commit_rob_output0.valid;
        monitor0_order     = commit_rob_output0.order;
        monitor0_inst      = commit_rob_output0.instr;
        monitor0_rs1_addr  = commit_rob_output0.rs1_addr;
        monitor0_rs2_addr  = commit_rob_output0.rs2_addr;
        monitor0_rs1_rdata = commit_rob_output0.rs1_rdata;
        monitor0_rs2_rdata = commit_rob_output0.rs2_rdata;
        monitor0_rd_addr   = commit_rob_output0.rd;
        monitor0_rd_wdata  = commit_rob_output0.rd_wdata;
        if (commit_rob_output0.opcode == op_jalr || commit_rob_output0.opcode == op_jal) monitor0_rd_wdata = commit_rob_output0.pc + 'd4; // Crutch Fix
        monitor0_pc_rdata  = commit_rob_output0.pc;
        monitor0_pc_wdata  = commit_rob_output0.pc_next;
        monitor0_mem_addr  = commit_rob_output0.mem_addr;
        monitor0_mem_rmask = commit_rob_output0.mem_rmask;
        monitor0_mem_wmask = commit_rob_output0.mem_wmask;
        monitor0_mem_rdata = commit_rob_output0.mem_rdata;
        monitor0_mem_wdata = commit_rob_output0.mem_wdata;
      end
      else begin
        monitor0_valid     = '0;
        monitor0_order     = '0;
        monitor0_inst      = '0;
        monitor0_rs1_addr  = '0;
        monitor0_rs2_addr  = '0;
        monitor0_rs1_rdata = '0;
        monitor0_rs2_rdata = '0;
        monitor0_rd_addr   = '0;
        monitor0_rd_wdata  = '0;
        monitor0_pc_rdata  = '0;
        monitor0_pc_wdata  = '0;
        monitor0_mem_addr  = '0;
        monitor0_mem_rmask = '0;
        monitor0_mem_wmask = '0;
        monitor0_mem_rdata = '0;
        monitor0_mem_wdata = '0;
      end

      if(commit_rob_status1) begin
        monitor1_valid     = commit_rob_output1.valid;
        monitor1_order     = commit_rob_output1.order;
        monitor1_inst      = commit_rob_output1.instr;
        monitor1_rs1_addr  = commit_rob_output1.rs1_addr;
        monitor1_rs2_addr  = commit_rob_output1.rs2_addr;
        monitor1_rs1_rdata = commit_rob_output1.rs1_rdata;
        monitor1_rs2_rdata = commit_rob_output1.rs2_rdata;
        monitor1_rd_addr   = commit_rob_output1.rd;
        monitor1_rd_wdata  = commit_rob_output1.rd_wdata;
        monitor1_pc_rdata  = commit_rob_output1.pc;
        monitor1_pc_wdata  = commit_rob_output1.pc_next;
        monitor1_mem_addr  = commit_rob_output1.mem_addr;
        monitor1_mem_rmask = commit_rob_output1.mem_rmask;
        monitor1_mem_wmask = commit_rob_output1.mem_wmask;
        monitor1_mem_rdata = commit_rob_output1.mem_rdata;
        monitor1_mem_wdata = commit_rob_output1.mem_wdata;
      end
      else begin
        monitor1_valid     = '0;
        monitor1_order     = '0;
        monitor1_inst      = '0;
        monitor1_rs1_addr  = '0;
        monitor1_rs2_addr  = '0;
        monitor1_rs1_rdata = '0;
        monitor1_rs2_rdata = '0;
        monitor1_rd_addr   = '0;
        monitor1_rd_wdata  = '0;
        monitor1_pc_rdata  = '0;
        monitor1_pc_wdata  = '0;
        monitor1_mem_addr  = '0;
        monitor1_mem_rmask = '0;
        monitor1_mem_wmask = '0;
        monitor1_mem_rdata = '0;
        monitor1_mem_wdata = '0;
      end
    end

    assign committing_dmem_write = (monitor0_valid && (monitor0_mem_wmask != 4'b0000)) || (monitor1_valid && (monitor1_mem_wmask != 4'b0000));

endmodule : cpu

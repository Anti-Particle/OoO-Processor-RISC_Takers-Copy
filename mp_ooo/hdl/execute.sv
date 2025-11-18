module execute
import centralized_params::*;
import rv32i_types::*;
(
  input  logic                         clk,
  input  logic                         rst,

  output logic                                    alu1_rsqueue_re,
  output logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] alu1_rsqueue_read_index,
  input  alu_transaction_t                        alu1_rsqueue_rdata,
  input  logic                                    alu1_rsqueue_empty,

  input  logic [1:0]                   alu1_rsqueue_ready_input  [ALU1_RES_Q_DEPTH],
  input  logic                         alu1_rsqueue_valid_inputs [ALU1_RES_Q_DEPTH],
  input  logic                         alu1_writeback_busy,
  output logic [PADDR_WIDTH-1:0]                   alu1_paddr1,
  output logic [PADDR_WIDTH-1:0]                   alu1_paddr2,
  input  logic [31:0]                  alu1_pdata1,
  input  logic [31:0]                  alu1_pdata2,

  output logic                                    mul1_rsqueue_re,
  output logic [$clog2(MUL1_RES_Q_DEPTH) - 1 : 0] mul1_rsqueue_read_index,
  input  mul_transaction_t                        mul1_rsqueue_rdata,
  input  logic                                    mul1_rsqueue_empty,

  input  logic [1:0]                   mul1_rsqueue_ready_input  [MUL1_RES_Q_DEPTH],
  input  logic                         mul1_rsqueue_valid_inputs [MUL1_RES_Q_DEPTH],
  input  logic                         mul1_writeback_busy,
  output logic [PADDR_WIDTH-1:0]                   mul1_paddr1,
  output logic [PADDR_WIDTH-1:0]                   mul1_paddr2,
  input  logic [31:0]                  mul1_pdata1,
  input  logic [31:0]                  mul1_pdata2,

  output logic                                    div1_rsqueue_re,
  output logic [$clog2(DIV1_RES_Q_DEPTH) - 1 : 0] div1_rsqueue_read_index,
  input  div_transaction_t                        div1_rsqueue_rdata,
  input  logic                                    div1_rsqueue_empty,

  input  logic [1:0]                   div1_rsqueue_ready_input  [DIV1_RES_Q_DEPTH],
  input  logic                         div1_rsqueue_valid_inputs [DIV1_RES_Q_DEPTH],
  input  logic                         div1_writeback_busy,
  output logic [PADDR_WIDTH-1:0]                   div1_paddr1,
  output logic [PADDR_WIDTH-1:0]                   div1_paddr2,
  input  logic [31:0]                  div1_pdata1,
  input  logic [31:0]                  div1_pdata2,

  output logic                                   br1_rsqueue_re,
  output logic [$clog2(BR1_RES_Q_DEPTH) - 1 : 0] br1_rsqueue_read_index,
  input  br_cmp_transaction_t                    br1_rsqueue_rdata,
  input  logic                                   br1_rsqueue_empty,

  input  logic [1:0]                   br1_rsqueue_ready_input  [BR1_RES_Q_DEPTH],
  input  logic                         br1_rsqueue_valid_inputs [BR1_RES_Q_DEPTH],
  input  logic                         br1_writeback_busy,
  output logic [PADDR_WIDTH-1:0]                   br1_paddr1,
  output logic [PADDR_WIDTH-1:0]                   br1_paddr2,
  input  logic [31:0]                  br1_pdata1,
  input  logic [31:0]                  br1_pdata2,

  output logic                                    mem1_rsqueue_re,
  //output logic [$clog2(MEM1_RES_Q_DEPTH) - 1 : 0] mem1_rsqueue_read_index,
  input  mem_transaction_t                        mem1_rsqueue_rdata,
  input  logic                                    mem1_rsqueue_empty,

  input  logic [5:0]                   mem1_cdb_paddr_ready,
  input  logic                         mem1_cdb_paddr_valid,

  input  logic                         mem1_writeback_busy,
  output logic [PADDR_WIDTH-1:0]                   mem1_paddr1,
  output logic [PADDR_WIDTH-1:0]                   mem1_paddr2,
  input  logic [31:0]                  mem1_pdata1,
  input  logic [31:0]                  mem1_pdata2,  

  input  logic        committing_dmem_write,

  output logic        sent_store_to_wb,

  output logic        store_in_progress,
  output logic        store_in_progress_flopped,

  input  logic        dcache_is_holding,

  input  logic        dcache_started_holding,

  output ex_wb_t      alu1_wb_out,
  output ex_wb_t      mul1_wb_out,
  output ex_wb_t      div1_wb_out,
  output ex_wb_t      br1_wb_out,
  output ex_wb_t      mem1_wb_out,

  output logic [31:0] dmem_addr,
  output logic [3:0]  dmem_rmask,
  output logic [3:0]  dmem_wmask,
  input  logic [31:0] dmem_rdata,
  output logic [31:0] dmem_wdata,
  input  logic        dmem_resp,
  input  logic [31:0] dmem_raddr,

  input logic comm_branch_taken
  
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

  assign div1_stall = 1'b0;

  logic [31:0] alu1_a, alu1_b;
  logic [31:0] alu1_out;
  logic [2:0]  alu1_op;

  logic [31:0] alu1_out_router;

  logic [31:0] cmp1_a, cmp1_b;
  logic        cmp1_out;
  logic [2:0]  cmp1_op;

  logic [31:0] cmp1_out_router;

  //=============================================
  //                MEM1
  //=============================================

  logic        mem1_begin;
  logic        mem1_begin_pulse;
  logic        mem1_finished;
  logic [2:0]  remember_mem1_op;
  logic        remember_mem1_is_store;
  logic        remember_mem1_valid;
  logic        mem1_went_to_wb;
  logic        mem1_busy;

  logic [31:0] mem1_addr;
  logic [3:0]  mem1_rmask;
  logic [3:0]  mem1_wmask;
  logic [31:0] mem1_rdata;
  logic [31:0] mem1_wdata;

  logic [31:0] remember_dmem_addr;
  logic [3:0]  remember_dmem_rmask;
  logic [3:0]  remember_dmem_wmask;
  logic [31:0] remember_dmem_rdata;
  logic [31:0] remember_dmem_wdata;

  //=============================================


  logic [ALU1_RES_Q_DEPTH-1:0] alu1_rs1_readys;
  logic [ALU1_RES_Q_DEPTH-1:0] alu1_rs2_readys;
  logic [ALU1_RES_Q_DEPTH-1:0] alu1_valids;

  logic [MUL1_RES_Q_DEPTH-1:0] mul1_rs1_readys;
  logic [MUL1_RES_Q_DEPTH-1:0] mul1_rs2_readys;
  logic [MUL1_RES_Q_DEPTH-1:0] mul1_valids;

  logic [DIV1_RES_Q_DEPTH-1:0] div1_rs1_readys;
  logic [DIV1_RES_Q_DEPTH-1:0] div1_rs2_readys;
  logic [DIV1_RES_Q_DEPTH-1:0] div1_valids;

  logic [BR1_RES_Q_DEPTH-1:0]  br1_rs1_readys;
  logic [BR1_RES_Q_DEPTH-1:0]  br1_rs2_readys;
  logic [BR1_RES_Q_DEPTH-1:0]  br1_valids;


  //mem_transaction_t memory_transaction_in_queue;

  //logic mem1_valid;
  logic mem1_read_rs1_ready;
  logic mem1_read_rs2_ready;
  logic [5:0] mem1_read_paddr1;
  logic [5:0] mem1_read_paddr2;
  logic mem1_inst_valid;

  assign mem1_inst_valid      = mem1_rsqueue_rdata.valid;
  assign mem1_read_rs1_ready  = mem1_rsqueue_rdata.rs1_ready;
  assign mem1_read_rs2_ready  = mem1_rsqueue_rdata.rs2_ready;

  assign mem1_read_paddr1 = mem1_rsqueue_rdata.mem_base_paddr1;
  assign mem1_read_paddr2 = mem1_rsqueue_rdata.mem_src_paddr2;

  logic mem1_upd_rs1_ready;
  logic mem1_upd_rs2_ready;

  always_ff @(posedge clk) begin
    if(rst || mem1_rsqueue_re) begin
      mem1_upd_rs1_ready <= 1'b0;
      mem1_upd_rs2_ready <= 1'b0;
    end
    else if((mem1_cdb_paddr_ready == mem1_read_paddr1) && mem1_cdb_paddr_valid)
      mem1_upd_rs1_ready <= 1'b1;
    else if((mem1_cdb_paddr_ready == mem1_read_paddr2) && mem1_cdb_paddr_valid)
      mem1_upd_rs2_ready <= 1'b1;
  end


  logic  mem_inst_store_ready;
  assign mem_inst_store_ready = mem1_inst_valid && (mem1_read_rs1_ready) 
                                                && (mem1_read_rs2_ready);

  logic  mem_inst_load_ready;
  assign mem_inst_load_ready  = mem1_inst_valid && (mem1_read_rs1_ready);


  logic  is_mem1_store_inst;
  assign is_mem1_store_inst = mem1_rsqueue_rdata.is_store;

  logic  is_mem1_load_inst;
  assign is_mem1_load_inst = !is_mem1_store_inst;

  logic mem1_to_pop_valid;
  assign mem1_to_pop_valid = mem1_rsqueue_rdata.valid;

  mem_transaction_t mem1_transaction_to_pop;
  assign mem1_transaction_to_pop = mem1_rsqueue_rdata;

  logic  dont_store_sent_store_to_wb;
  assign dont_store_sent_store_to_wb = mem1_rsqueue_rdata.sent_store_to_wb;

  mem_transaction_t mem1_hold_transaction;

  logic [31:0]  hold_dmem_rdata;
  logic [3:0]   hold_dmem_rmask;
  logic [2:0]   hold_dmem_funct3;
  logic [31:0]  hold_dmem_addr;

  logic mem1_wb_was_busy;
  logic mem1_wb_was_busy_store;

  assign mem1_addr = mem1_pdata1 + {{20{mem1_transaction_to_pop.mem_imm[11]}}, mem1_transaction_to_pop.mem_imm};

  assign mem1_paddr1 = mem1_transaction_to_pop.mem_base_paddr1;
  assign mem1_paddr2 = mem1_transaction_to_pop.mem_src_paddr2;

  logic dmem_busy;

  logic [31:0] mem1_pdata2_sink;
  assign mem1_pdata2_sink = mem1_pdata2;

  logic mem1_already_stored;

  logic [31:0] next_mem_rdata, next_mem_rdata_hold;
  logic [31:0] next_rd_v, next_rd_v_hold;

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken)
      store_in_progress_flopped <= 1'b0;
    else if(dmem_resp && store_in_progress_flopped && dcache_started_holding)
      store_in_progress_flopped <= 1'b0;
    else if(committing_dmem_write)
      store_in_progress_flopped <= 1'b1;
  end

  assign store_in_progress = committing_dmem_write || store_in_progress_flopped;

  always_comb begin
    next_mem_rdata      = 'x;
    next_mem_rdata_hold = 'x;
    next_rd_v           = 'x;
    next_rd_v_hold      = 'x;

    unique case(hold_dmem_rmask)
      4'b1111: begin
        next_mem_rdata      = dmem_rdata;
        next_mem_rdata_hold = hold_dmem_rdata;
        next_rd_v           = dmem_rdata;
        next_rd_v_hold      = hold_dmem_rdata;
      end
      4'b0011: begin
        if(hold_dmem_funct3 == lhu) begin
          next_mem_rdata      = dmem_rdata;
          next_mem_rdata_hold = hold_dmem_rdata;
          next_rd_v           = {{16{1'b0}}, dmem_rdata[15:0]};
          next_rd_v_hold      = {{16{1'b0}}, hold_dmem_rdata[15:0]};
        end
        else if(hold_dmem_funct3 == lh) begin
          next_mem_rdata      = dmem_rdata;
          next_mem_rdata_hold = hold_dmem_rdata;
          next_rd_v           = {{16{dmem_rdata[15]}}, dmem_rdata[15:0]};
          next_rd_v_hold      = {{16{hold_dmem_rdata[15]}}, hold_dmem_rdata[15:0]};
        end
      end
      4'b1100: begin
        if(hold_dmem_funct3 == lhu) begin
          next_mem_rdata      = dmem_rdata;
          next_mem_rdata_hold = hold_dmem_rdata;
          next_rd_v           = {{16{1'b0}}, dmem_rdata[31:16]};
          next_rd_v_hold      = {{16{1'b0}}, hold_dmem_rdata[31:16]};
        end
        else if(hold_dmem_funct3 == lh) begin
          next_mem_rdata      = dmem_rdata;
          next_mem_rdata_hold = hold_dmem_rdata;
          next_rd_v           = {{16{dmem_rdata[31]}}, dmem_rdata[31:16]};
          next_rd_v_hold      = {{16{hold_dmem_rdata[31]}}, hold_dmem_rdata[31:16]};
        end
      end
      4'b0001: begin
        if(hold_dmem_funct3 == lbu) begin
          next_mem_rdata      = dmem_rdata;
          next_mem_rdata_hold = hold_dmem_rdata;
          next_rd_v           = {{24{1'b0}}, dmem_rdata[7:0]};
          next_rd_v_hold      = {{24{1'b0}}, hold_dmem_rdata[7:0]};
        end
        else if(hold_dmem_funct3 == lb) begin
          next_mem_rdata      = dmem_rdata;
          next_mem_rdata_hold = hold_dmem_rdata;
          next_rd_v           = {{24{dmem_rdata[7]}}, dmem_rdata[7:0]};
          next_rd_v_hold      = {{24{hold_dmem_rdata[7]}}, hold_dmem_rdata[7:0]};
        end
      end
      4'b0010: begin
        if(hold_dmem_funct3 == lbu) begin
          next_mem_rdata      = dmem_rdata;
          next_mem_rdata_hold = hold_dmem_rdata;
          next_rd_v           = {{24{1'b0}}, dmem_rdata[15:8]};
          next_rd_v_hold      = {{24{1'b0}}, hold_dmem_rdata[15:8]};
        end
        else if(hold_dmem_funct3 == lb) begin
          next_mem_rdata      = dmem_rdata;
          next_mem_rdata_hold = hold_dmem_rdata;
          next_rd_v           = {{24{dmem_rdata[15]}}, dmem_rdata[15:8]};
          next_rd_v_hold      = {{24{hold_dmem_rdata[15]}}, hold_dmem_rdata[15:8]};
        end
      end
      4'b0100: begin
        if(hold_dmem_funct3 == lbu) begin
          next_mem_rdata      = dmem_rdata;
          next_mem_rdata_hold = hold_dmem_rdata;
          next_rd_v           = {{24{1'b0}}, dmem_rdata[23:16]};
          next_rd_v_hold      = {{24{1'b0}}, hold_dmem_rdata[23:16]};
        end
        else if(hold_dmem_funct3 == lb) begin
          next_mem_rdata      = dmem_rdata;
          next_mem_rdata_hold = hold_dmem_rdata;
          next_rd_v           = {{24{dmem_rdata[23]}}, dmem_rdata[23:16]};
          next_rd_v_hold      = {{24{hold_dmem_rdata[23]}}, hold_dmem_rdata[23:16]};
        end
      end
      4'b1000: begin
        if(hold_dmem_funct3 == lbu) begin
          next_mem_rdata      = dmem_rdata;
          next_mem_rdata_hold = hold_dmem_rdata;
          next_rd_v           = {{24{1'b0}}, dmem_rdata[31:24]};
          next_rd_v_hold      = {{24{1'b0}}, hold_dmem_rdata[31:24]};
        end
        else if(hold_dmem_funct3 == lb) begin
          next_mem_rdata      = dmem_rdata;
          next_mem_rdata_hold = hold_dmem_rdata;
          next_rd_v           = {{24{dmem_rdata[31]}}, dmem_rdata[31:24]};
          next_rd_v_hold      = {{24{hold_dmem_rdata[31]}}, hold_dmem_rdata[31:24]};
        end
      end
      default: begin 
        next_mem_rdata      = 'x;
        next_mem_rdata_hold = 'x;
        next_rd_v           = 'x;
        next_rd_v_hold      = 'x;
      end
    endcase
  end


  logic is_holding_sink;
  assign is_holding_sink = dcache_is_holding;

  logic dcache_started_holding_sink;
  assign dcache_started_holding_sink = dcache_started_holding;

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken) begin
      hold_dmem_rdata <= '0;
      dmem_addr       <= '0;
      dmem_rmask      <= '0;
      dmem_wmask      <= '0;
      dmem_busy       <= 1'b0;
      dmem_wdata      <= '0;

      hold_dmem_addr <= '0;
      hold_dmem_funct3 <= '0;
      hold_dmem_rmask <= '0;
    end
    else if(dmem_resp && dcache_started_holding) begin
      hold_dmem_rdata <= dmem_rdata;
      dmem_addr       <= '0;
      dmem_rmask      <= '0;
      dmem_wmask      <= '0;
      dmem_busy       <= 1'b0;
      dmem_wdata      <= '0;
    end
    else if(!mem1_rsqueue_empty && mem1_to_pop_valid && is_mem1_load_inst && mem_inst_load_ready) begin

      dmem_busy      <= 1'b1;
      
      dmem_addr      <= {mem1_addr[31:2], 2'b00};
      hold_dmem_addr <= {mem1_addr[31:2], 2'b00};

      hold_dmem_funct3 <= mem1_transaction_to_pop.mem_funct3;
      
      unique case (mem1_transaction_to_pop.mem_funct3)
      lw: begin //also sw
        dmem_rmask      <= 4'b1111;
        hold_dmem_rmask <= 4'b1111;
      end
      lh, lhu: begin //also sh
        dmem_rmask      <= 4'b0011 << {mem1_addr[1], 1'b0};
        hold_dmem_rmask <= 4'b0011 << {mem1_addr[1], 1'b0};
      end
      lb, lbu: begin //also sb
        dmem_rmask      <= 4'b0001 << mem1_addr[1:0];
        hold_dmem_rmask <= 4'b0001 << mem1_addr[1:0];
      end
      default: begin
        dmem_rmask      <= 'x;
        hold_dmem_rmask <= 'x;
      end
      endcase

      dmem_wmask <= '0;
    end
    else if(committing_dmem_write) begin
      dmem_busy  <= 1'b1;
      
      dmem_addr  <= {mem1_addr[31:2], 2'b00};

      dmem_wdata <= (mem1_transaction_to_pop.rs2_addr == '0) ? '0 : (mem1_pdata2 << (mem1_addr[1:0] * 8));

      //hold_dmem_addr <= {mem1_addr[31:2], 2'b00};

      //hold_dmem_funct3 <= mem1_transaction_to_pop.mem_funct3;
      
      unique case (mem1_transaction_to_pop.mem_funct3)
      sw: begin //also sw
        dmem_wmask  <= 4'b1111;
      end
      sh: begin //also sh
        dmem_wmask  <= 4'b0011 << {mem1_addr[1], 1'b0};
      end
      sb: begin //also sb
        dmem_wmask  <= 4'b0001 << mem1_addr[1:0];
      end
      default: begin
        dmem_wmask  <= 'x;
      end
      endcase
    end
  end

  always_comb begin
    sent_store_to_wb = 1'b0;

    if(is_mem1_store_inst && !mem1_rsqueue_empty && mem1_to_pop_valid && mem_inst_store_ready && !mem1_writeback_busy)
      sent_store_to_wb = 1'b1;
    else if(is_mem1_store_inst && mem1_wb_was_busy_store && !mem1_writeback_busy)
      sent_store_to_wb = 1'b1;
  end

  always_comb begin
    mem1_rsqueue_re = 1'b0;

  //LOADS
    if(is_mem1_load_inst && dmem_resp && !mem1_writeback_busy && !mem1_rsqueue_empty && (dmem_raddr == dmem_addr) && dcache_started_holding)
      mem1_rsqueue_re = 1'b1;
    else if(is_mem1_load_inst && mem1_wb_was_busy && !mem1_writeback_busy && !mem1_rsqueue_empty)
      mem1_rsqueue_re = 1'b1;

      //STORES
    else if(is_mem1_store_inst && !mem1_rsqueue_empty && mem1_to_pop_valid && mem1_already_stored && mem_inst_store_ready && dmem_resp && !mem1_rsqueue_empty && dcache_started_holding)
      mem1_rsqueue_re = 1'b1;
    else if(is_mem1_store_inst && mem1_wb_was_busy_store && mem1_already_stored && !mem1_writeback_busy && !mem1_rsqueue_empty && dmem_resp && dcache_started_holding)
      mem1_rsqueue_re = 1'b1;
  end

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken || (mem1_rsqueue_re && is_mem1_store_inst) || (is_mem1_store_inst && !mem1_rsqueue_empty && mem1_to_pop_valid && mem1_already_stored && mem_inst_store_ready && dmem_resp && dcache_started_holding && !mem1_rsqueue_empty))
      mem1_already_stored <= 1'b0;
    else if(is_mem1_store_inst && !mem1_rsqueue_empty && mem1_to_pop_valid && !mem1_already_stored && mem_inst_store_ready && !mem1_writeback_busy)
      mem1_already_stored <= 1'b1;
    else if(is_mem1_store_inst && mem1_wb_was_busy_store && !mem1_already_stored && !mem1_writeback_busy)
      mem1_already_stored <= 1'b1;
  end

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken) begin
      mem1_wb_out            <= '0;
      mem1_wb_was_busy       <= '0;
      mem1_wb_was_busy_store <= '0;
    end
    else if(is_mem1_load_inst && dmem_resp && dcache_started_holding && !mem1_writeback_busy && !mem1_rsqueue_empty && dmem_raddr == dmem_addr) begin
      mem1_wb_out.valid <= 1'b1;

      mem1_wb_out.pdest     <= mem1_transaction_to_pop.pdest;
      mem1_wb_out.rd        <= mem1_transaction_to_pop.rd_addr;
      mem1_wb_out.rob_index <= mem1_transaction_to_pop.rob_index;

      mem1_wb_out.order     <= mem1_transaction_to_pop.order;
      mem1_wb_out.instr     <= mem1_transaction_to_pop.instr;
      mem1_wb_out.rs1_addr  <= mem1_transaction_to_pop.rs1_addr;
      mem1_wb_out.rs2_addr  <= mem1_transaction_to_pop.rs2_addr;
      mem1_wb_out.rs1_rdata <= mem1_pdata1;
      mem1_wb_out.rs2_rdata <= '0;
      mem1_wb_out.pc        <= mem1_transaction_to_pop.pc;
      mem1_wb_out.pc_next   <= mem1_transaction_to_pop.pc_next;

      mem1_wb_out.mem_addr  <= hold_dmem_addr;
      mem1_wb_out.mem_rmask <= hold_dmem_rmask;
      mem1_wb_out.mem_wmask <= '0;
      mem1_wb_out.mem_wdata <= '0;

      mem1_wb_out.mem_rdata <= next_mem_rdata;
      mem1_wb_out.rd_v      <= next_rd_v;
        
    end
    else if(is_mem1_load_inst && dmem_resp && dcache_started_holding && mem1_writeback_busy && !mem1_rsqueue_empty && dmem_raddr == dmem_addr) begin
      mem1_wb_was_busy <= 1'b1;
    end
    else if(is_mem1_load_inst && mem1_wb_was_busy && !mem1_writeback_busy) begin

      mem1_wb_was_busy  <= 1'b1;

      mem1_wb_out.valid <= 1'b1;

      mem1_wb_out.pdest     <= mem1_transaction_to_pop.pdest;
      mem1_wb_out.rd        <= mem1_transaction_to_pop.rd_addr;
      mem1_wb_out.rob_index <= mem1_transaction_to_pop.rob_index;

      mem1_wb_out.order     <= mem1_transaction_to_pop.order;
      mem1_wb_out.instr     <= mem1_transaction_to_pop.instr;
      mem1_wb_out.rs1_addr  <= mem1_transaction_to_pop.rs1_addr;
      mem1_wb_out.rs2_addr  <= mem1_transaction_to_pop.rs2_addr;
      mem1_wb_out.rs1_rdata <= mem1_pdata1;
      mem1_wb_out.rs2_rdata <= '0;
      mem1_wb_out.pc        <= mem1_transaction_to_pop.pc;
      mem1_wb_out.pc_next   <= mem1_transaction_to_pop.pc_next;

      mem1_wb_out.mem_addr  <= hold_dmem_addr;
      mem1_wb_out.mem_rmask <= hold_dmem_rmask;
      mem1_wb_out.mem_wmask <= '0;
      mem1_wb_out.mem_wdata <= '0;


      mem1_wb_out.mem_rdata <= next_mem_rdata_hold;
      mem1_wb_out.rd_v      <= next_rd_v_hold;
        
    end

    //STORES
    else if(is_mem1_store_inst && !mem1_rsqueue_empty && mem1_to_pop_valid && mem_inst_store_ready && !mem1_writeback_busy && !dont_store_sent_store_to_wb) begin
      mem1_wb_out.valid <= 1'b1;

      mem1_wb_out.pdest     <= '0;
      mem1_wb_out.rd        <= '0;
      mem1_wb_out.rob_index <= mem1_transaction_to_pop.rob_index;
      mem1_wb_out.rd_v      <= '0;

      mem1_wb_out.order     <= mem1_transaction_to_pop.order;
      mem1_wb_out.instr     <= mem1_transaction_to_pop.instr;
      mem1_wb_out.rs1_addr  <= mem1_transaction_to_pop.rs1_addr;
      mem1_wb_out.rs2_addr  <= mem1_transaction_to_pop.rs2_addr;
      mem1_wb_out.rs1_rdata <= mem1_pdata1;
      mem1_wb_out.rs2_rdata <= (mem1_transaction_to_pop.rs2_addr == '0) ? '0 : mem1_pdata2;
      mem1_wb_out.pc        <= mem1_transaction_to_pop.pc;
      mem1_wb_out.pc_next   <= mem1_transaction_to_pop.pc_next;

      mem1_wb_out.mem_addr  <= {mem1_addr[31:2], 2'b00};
      mem1_wb_out.mem_rmask <= '0;
      mem1_wb_out.mem_wdata <= (mem1_transaction_to_pop.rs2_addr == '0) ? '0 : (mem1_pdata2 << (mem1_addr[1:0] * 8));
      mem1_wb_out.mem_rdata <= '0;
      
      mem1_wb_out.rd_v  <= '0;

      unique case (mem1_transaction_to_pop.mem_funct3)
        sw: begin //also sw
          mem1_wb_out.mem_wmask <= 4'b1111;
        end
        sh: begin //also sh
          mem1_wb_out.mem_wmask <= 4'b0011 << {mem1_addr[1], 1'b0};
        end
        sb: begin //also sb
          mem1_wb_out.mem_wmask <= 4'b0001 << mem1_addr[1:0];
        end
        default: begin
          mem1_wb_out.mem_wmask <= 'x;
        end
      endcase
    end
    else if(is_mem1_store_inst && !mem1_rsqueue_empty && mem1_to_pop_valid && mem_inst_store_ready && mem1_writeback_busy) begin
      mem1_wb_was_busy_store <= 1'b1;
    end
    else if(is_mem1_store_inst && mem1_wb_was_busy_store && !mem1_writeback_busy && !dont_store_sent_store_to_wb) begin
      mem1_wb_was_busy_store <= 1'b0;

      mem1_wb_out.valid <= 1'b1;

      mem1_wb_out.pdest     <= '0;
      mem1_wb_out.rd        <= '0;
      mem1_wb_out.rob_index <= mem1_transaction_to_pop.rob_index;
      mem1_wb_out.rd_v      <= '0;

      mem1_wb_out.order     <= mem1_transaction_to_pop.order;
      mem1_wb_out.instr     <= mem1_transaction_to_pop.instr;
      mem1_wb_out.rs1_addr  <= mem1_transaction_to_pop.rs1_addr;
      mem1_wb_out.rs2_addr  <= mem1_transaction_to_pop.rs2_addr;
      mem1_wb_out.rs1_rdata <= mem1_pdata1;
      mem1_wb_out.rs2_rdata <= (mem1_transaction_to_pop.rs2_addr == '0) ? '0 : mem1_pdata2;
      mem1_wb_out.pc        <= mem1_transaction_to_pop.pc;
      mem1_wb_out.pc_next   <= mem1_transaction_to_pop.pc_next;

      mem1_wb_out.mem_addr  <= {mem1_addr[31:2], 2'b00};
      mem1_wb_out.mem_rmask <= '0;
      mem1_wb_out.mem_wdata <= (mem1_transaction_to_pop.rs2_addr == '0) ? '0 : (mem1_pdata2 << (mem1_addr[1:0] * 8));
      mem1_wb_out.mem_rdata <= '0;
      
      unique case (mem1_transaction_to_pop.mem_funct3)
        sw: begin //also sw
          mem1_wb_out.mem_wmask <= 4'b1111;
        end
        sh: begin //also sh
          mem1_wb_out.mem_wmask <= 4'b0011 << {mem1_addr[1], 1'b0};
        end
        sb: begin //also sb
          mem1_wb_out.mem_wmask <= 4'b0001 << mem1_addr[1:0];
        end
        default: begin
          mem1_wb_out.mem_wmask <= 'x;
        end
      endcase
    end
    else begin
      mem1_wb_out.valid <= '0;
      mem1_wb_out.rd_v  <= '0;
    end
  end



  always_comb begin
    for(integer i = 0; i < ALU1_RES_Q_DEPTH; i++) begin
      alu1_rs1_readys[i] = alu1_rsqueue_ready_input [i][0];
      alu1_rs2_readys[i] = alu1_rsqueue_ready_input [i][1];
      alu1_valids    [i] = alu1_rsqueue_valid_inputs[i];
    end
    for(integer i = 0; i < MUL1_RES_Q_DEPTH; i++) begin
      mul1_rs1_readys[i] = mul1_rsqueue_ready_input [i][0];
      mul1_rs2_readys[i] = mul1_rsqueue_ready_input [i][1];
      mul1_valids    [i] = mul1_rsqueue_valid_inputs[i];
    end
    for(integer i = 0; i < DIV1_RES_Q_DEPTH; i++) begin
      div1_rs1_readys[i] = div1_rsqueue_ready_input [i][0];
      div1_rs2_readys[i] = div1_rsqueue_ready_input [i][1];
      div1_valids    [i] = div1_rsqueue_valid_inputs[i];
    end
    for(integer i = 0; i < BR1_RES_Q_DEPTH; i++) begin
      br1_rs1_readys[i]  = br1_rsqueue_ready_input [i][0];
      br1_rs2_readys[i]  = br1_rsqueue_ready_input [i][1];
      br1_valids    [i]  = br1_rsqueue_valid_inputs[i];
    end
  end

  //assign mul1_a = '0;
  //assign mul1_b = '0;
  //assign mul1_stall = '0;
  //assign mul1_begin = '0;

  // assign div1_a = '0;
  // assign div1_b = '0;
  // assign div1_stall = '0;
  // assign div1_begin = '0;

  //assign alu1_a  = '0;
  //assign alu1_b  = '0;
  //assign alu1_op = '0;

  // assign cmp1_a  = '0;
  // assign cmp1_b  = '0;
  // assign cmp1_op = '0;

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

  logic                                    alu1_can_pop;
  logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] alu1_index_to_pop; // Chooses oldest instruction

  logic                                    mul1_can_pop;
  logic [$clog2(MUL1_RES_Q_DEPTH) - 1 : 0] mul1_index_to_pop; // Chooses oldest instruction

  logic                                    div1_can_pop;
  logic [$clog2(DIV1_RES_Q_DEPTH) - 1 : 0] div1_index_to_pop; // Chooses oldest instruction

  logic                                    br1_can_pop;
  logic [$clog2(BR1_RES_Q_DEPTH) - 1 : 0] br1_index_to_pop; // Chooses oldest instruction

  // logic                                    mem1_can_pop;
  // logic [$clog2(MEM1_RES_Q_DEPTH) - 1 : 0] mem1_index_to_pop; // Chooses oldest instruction


  logic [31:0]  dividend_edge_case;
  assign dividend_edge_case = 32'h80000000; // -2^(31)
  logic [31:0]  divisor_edge_case;
  assign divisor_edge_case  = '1;  // -1 

  logic div1_was_busy;
  div_transaction_t div1_rsdata_hold;
  
  div_transaction_t div1_correct_rdata;
  assign div1_correct_rdata = div1_was_busy ? div1_rsdata_hold : div1_rsqueue_rdata;

  logic is_overflow_edge_case;
  assign is_overflow_edge_case = (div1_correct_rdata.div_operation[0] == 1'b0) && 
                                 (div1_pdata1 == dividend_edge_case) &&
                                 (div1_pdata2 == divisor_edge_case);
  //div1_correct_rdata.div_operation[0] == 1'b0 for both signed div and signed rem and 1 for unsigned
  logic remember_overflow_edge_case;


  //JUST POPPED

  logic mul1_just_popped;

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken)
      mul1_just_popped <= 1'b0;
    else if(!mul1_finished)
      mul1_just_popped <= 1'b0;
    else if(mul1_can_pop)
      mul1_just_popped <= 1'b1;
  end


  logic div1_just_popped;

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken)
      div1_just_popped <= 1'b0;
    else if(!div1_finished)
      div1_just_popped <= 1'b0;
    else if(div1_can_pop)
      div1_just_popped <= 1'b1;
  end

  // logic mem1_just_popped;

  // always_ff @(posedge clk) begin
  //   if(rst)
  //     mem1_just_popped <= 1'b0;
  //   else if(!mem1_finished)
  //     mem1_just_popped <= 1'b0;
  //   else if(mem1_can_pop)
  //     mem1_just_popped <= 1'b1;
  // end


  //WAS BUSY
  //ALU1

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

  //BR1

  logic br1_was_busy;

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken)
      br1_was_busy <= 1'b0;
    else if(br1_writeback_busy)
      br1_was_busy <= 1'b1;
    else if(!br1_writeback_busy && br1_was_busy)
      br1_was_busy <= 1'b0;
  end

  br_cmp_transaction_t br1_rsdata_hold;

  always_ff @(posedge clk) begin
    if(rst || comm_branch_taken)
      br1_rsdata_hold <= '0;
    else if(br1_writeback_busy && !br1_was_busy)
      br1_rsdata_hold <= br1_rsqueue_rdata;
  end

  br_cmp_transaction_t br1_correct_rdata;
  assign br1_correct_rdata = br1_was_busy ? br1_rsdata_hold : br1_rsqueue_rdata;

  //MUL1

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

  //DIV1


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


  //MEM1

  // logic mem1_was_busy;

  // always_ff @(posedge clk) begin
  //   if(rst)
  //     mem1_was_busy <= 1'b0;
  //   else if(mem1_writeback_busy)
  //     mem1_was_busy <= 1'b1;
  //   else if(!mem1_writeback_busy && mem1_was_busy)
  //     mem1_was_busy <= 1'b0;
  // end

  // mem_transaction_t mem1_rsdata_hold;

  // always_ff @(posedge clk) begin
  //   if(rst)
  //     mem1_rsdata_hold <= '0;
  //   else if(mem1_writeback_busy && !mem1_was_busy)
  //     mem1_rsdata_hold <= mem1_rsqueue_rdata;
  // end

  // mem_transaction_t mem1_correct_rdata;
  // assign mem1_correct_rdata = mem1_was_busy ? mem1_rsdata_hold : mem1_rsqueue_rdata;

  //END CORRECT RDATA



  always_comb begin : POPPING_FROM_QUEUES

    alu1_can_pop      = 1'b0;
    mul1_can_pop      = 1'b0;
    div1_can_pop      = 1'b0;
    br1_can_pop       = 1'b0;
    //mem1_can_pop      = 1'b0;

    alu1_index_to_pop = '0;
    mul1_index_to_pop = '0;
    div1_index_to_pop = '0;
    br1_index_to_pop  = '0;
    //mem1_index_to_pop = '0;

    alu1_rsqueue_re   = 1'b0;
    mul1_rsqueue_re   = 1'b0;
    div1_rsqueue_re   = 1'b0;
    br1_rsqueue_re    = 1'b0;
    //mem1_rsqueue_re   = 1'b0;

    alu1_rsqueue_read_index = '0;
    mul1_rsqueue_read_index = '0;
    div1_rsqueue_read_index = '0;
    br1_rsqueue_read_index  = '0;

    //ALU1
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
    //END ALU1


    //MUL1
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
    //END MUL1

    //DIV1
    if(!div1_writeback_busy && !div1_rsqueue_empty && div1_finished) begin
      for(integer unsigned i = DIV1_RES_Q_DEPTH; i > 0; i--) begin  //choose oldest instruction
        if(!div1_can_pop && div1_valids[i-1] && div1_rs1_readys[i-1] && div1_rs2_readys[i-1]) begin
          div1_can_pop      = 1'b1;
          div1_index_to_pop = $clog2(DIV1_RES_Q_DEPTH)' (i-1);  
        end
      end
    end

    if(div1_can_pop && !div1_just_popped) begin
      div1_rsqueue_re         = 1'b1;
      div1_rsqueue_read_index = div1_index_to_pop;
    end
    //END DIV1

    //BR1
    if(!br1_writeback_busy && !br1_rsqueue_empty) begin
      for(integer unsigned i = BR1_RES_Q_DEPTH; i > 0; i--) begin  //choose oldest instruction
        if(!br1_can_pop && br1_valids[i-1] && br1_rs1_readys[i-1] && br1_rs2_readys[i-1]) begin
          br1_can_pop      = 1'b1;
          br1_index_to_pop = $clog2(BR1_RES_Q_DEPTH)' (i-1); 
        end
      end
    end

    if(br1_can_pop) begin
      br1_rsqueue_re         = 1'b1;
      br1_rsqueue_read_index = br1_index_to_pop;
    end
    //END BR1

    // //MEM1
    // if(!mem1_writeback_busy && !mem1_rsqueue_empty && mem1_finished) begin
    //   if(mem1_inst_valid && ((is_mem1_store_inst && mem_inst_store_ready) || (!is_mem1_store_inst && mem_inst_load_ready))) begin
    //     mem1_can_pop = 1'b1;
    //   end
    // end

    // // if(mem1_can_pop) begin
    // //   mem1_rsqueue_re         = 1'b1;
    // // end
    // //END MEM1

  end 

  // ===================================================
  //                      ALU1
  // ===================================================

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

  // ===================================================
  //                      BR1
  // ===================================================
  always_comb begin : BR1_OPERANDS
    br1_wb_out = '0;
    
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
      br1_wb_out.branch_taken = 1'b1;
    end
    else if(br1_correct_rdata.is_jalr) begin
      cmp1_out_router = br1_correct_rdata.pc_next;
      br1_wb_out.branch_taken = 1'b1;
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

    br1_wb_out.order = br1_correct_rdata.order;
    br1_wb_out.instr = br1_correct_rdata.instr;
    br1_wb_out.rs1_addr = br1_correct_rdata.rs1_addr;
    br1_wb_out.rs2_addr = br1_correct_rdata.rs2_addr;
    br1_wb_out.rs1_rdata = br1_pdata1;
    br1_wb_out.rs2_rdata = br1_pdata2;
    br1_wb_out.pc = br1_correct_rdata.pc;
    if(br1_correct_rdata.is_branch && cmp1_out) begin
      br1_wb_out.pc_next = br1_correct_rdata.pc + br1_correct_rdata.br_offset;
    end
    else if(br1_correct_rdata.is_jal) begin
      br1_wb_out.pc_next = br1_correct_rdata.pc + {{11{br1_correct_rdata.jal_imm[20]}}, br1_correct_rdata.jal_imm[20:1], 1'b0};
      br1_wb_out.rd_v = br1_correct_rdata.pc_next;
    end
    else if(br1_correct_rdata.is_jalr) begin
      br1_wb_out.pc_next = (br1_wb_out.rs1_rdata + {{20{br1_correct_rdata.br_cmp_imm[11]}}, br1_correct_rdata.br_cmp_imm[11:0]}) & 32'hFFFF_FFFE;
      br1_wb_out.rd_v = br1_correct_rdata.pc_next;
    end
    else begin
      br1_wb_out.pc_next = br1_correct_rdata.pc_next;
    end
  end

  // ===================================================
  //                      MUL1
  // ===================================================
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
      mul1_wb_out[103:0] <= '0;
      //mul1_wb_out.pdest     <= '0;
      //mul1_wb_out.rd        <= '0;
      //mul1_wb_out.rob_index <= '0;
      remember_mul1_valid   <= 1'b0;
    end
    else if(mul1_begin) begin
      remember_mul1_op      <= mul1_correct_rdata.mul_operation;
      //mul1_wb_out.pdest     <= mul1_correct_rdata.pdest;
      //mul1_wb_out.rd        <= mul1_correct_rdata.rd_addr;
      //mul1_wb_out.rob_index <= mul1_correct_rdata.rob_index;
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

    // if(mul1_correct_rdata.valid && !mul1_busy && !mul1_rsqueue_empty && mul1_correct_rdata.rs1_ready && mul1_correct_rdata.rs2_ready)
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

  // ===================================================
  //                    END MUL1
  // ===================================================



  // ===================================================
  //                      DIV1
  // ===================================================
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
      //div1_wb_out.pdest     <= '0;
      //div1_wb_out.rd        <= '0;
      //div1_wb_out.rob_index <= '0;
      remember_div1_valid   <= 1'b0;
    end
    else if(div1_begin) begin
      remember_div1_op      <= div1_correct_rdata.div_operation;
      // div1_wb_out.pdest     <= div1_correct_rdata.pdest;
      // div1_wb_out.rd        <= div1_correct_rdata.rd_addr;
      // div1_wb_out.rob_index <= div1_correct_rdata.rob_index;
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

    // if(div1_correct_rdata.valid && !div1_busy && !div1_rsqueue_empty && div1_correct_rdata.rs1_ready && div1_correct_rdata.rs2_ready)
    if(!div1_busy && !div1_rsqueue_empty) begin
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
    end
    else begin
      if(div1_finished && remember_div1_valid && !div1_writeback_busy) begin
        div1_wb_out.valid <= 1'b1;

        div1_wb_out.order <= div1_correct_rdata.order;
        div1_wb_out.instr <= div1_correct_rdata.instr;
        div1_wb_out.rs1_addr <= div1_correct_rdata.rs1_addr;
        div1_wb_out.rs2_addr <= div1_correct_rdata.rs2_addr;
        div1_wb_out.rs1_rdata <= div1_pdata1;
        div1_wb_out.rs2_rdata <= div1_pdata2;
        div1_wb_out.pc <= div1_correct_rdata.pc;
        div1_wb_out.pc_next <= div1_correct_rdata.pc_next;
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
    end
  end

  // ===================================================
  //                    END DIV1
  // ===================================================


  // ===================================================
  //                      MEM1
  // ===================================================


  // ===================================================
  //                    END MEM1
  // ===================================================

endmodule : execute
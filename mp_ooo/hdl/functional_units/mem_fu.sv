module mem_fu
import centralized_params::*;
import rv32i_types::*;
(
  input  logic                                    clk,
  input  logic                                    rst,

  output logic                                    mem1_rsqueue_re,
  //output logic [$clog2(MEM1_RES_Q_DEPTH) - 1 : 0] mem1_rsqueue_read_index,
  input  mem_transaction_t                        mem1_rsqueue_rdata,
  input  logic                                    mem1_rsqueue_empty,

  input  logic                                    mem1_writeback_busy,
  output logic [PADDR_WIDTH-1:0]                  mem1_paddr1,
  output logic [PADDR_WIDTH-1:0]                  mem1_paddr2,
  input  logic [31:0]                             mem1_pdata1,
  input  logic [31:0]                             mem1_pdata2,  

  input  logic                                    committing_dmem_write,
  output logic                                    sent_store_to_wb,
  output logic                                    store_in_progress,
  output logic                                    store_in_progress_flopped,
  input  logic                                    dcache_is_holding,
  input  logic                                    dcache_started_holding,

  output ex_wb_t                                  mem1_wb_out,

  output logic [31:0]                             dmem_addr,
  output logic [3:0]                              dmem_rmask,
  output logic [3:0]                              dmem_wmask,
  input  logic [31:0]                             dmem_rdata,
  output logic [31:0]                             dmem_wdata,
  input  logic                                    dmem_resp,
  input  logic [31:0]                             dmem_raddr,

  input  logic                                    branch_mispredict
);


  logic [31:0] mem1_addr;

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


  logic  mem_inst_store_ready;
  assign mem_inst_store_ready = mem1_inst_valid && mem1_read_rs1_ready && mem1_read_rs2_ready;

  logic  mem_inst_load_ready;
  assign mem_inst_load_ready  = mem1_inst_valid && mem1_read_rs1_ready;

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
    if(rst || branch_mispredict)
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
    if(rst || branch_mispredict) begin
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
    if(rst || branch_mispredict || (mem1_rsqueue_re && is_mem1_store_inst) || (is_mem1_store_inst && !mem1_rsqueue_empty && mem1_to_pop_valid && mem1_already_stored && mem_inst_store_ready && dmem_resp && dcache_started_holding && !mem1_rsqueue_empty))
      mem1_already_stored <= 1'b0;
    else if(is_mem1_store_inst && !mem1_rsqueue_empty && mem1_to_pop_valid && !mem1_already_stored && mem_inst_store_ready && !mem1_writeback_busy)
      mem1_already_stored <= 1'b1;
    else if(is_mem1_store_inst && mem1_wb_was_busy_store && !mem1_already_stored && !mem1_writeback_busy)
      mem1_already_stored <= 1'b1;
  end

  always_ff @(posedge clk) begin
    if(rst || branch_mispredict || store_in_progress || committing_dmem_write || store_in_progress_flopped) begin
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

endmodule : mem_fu

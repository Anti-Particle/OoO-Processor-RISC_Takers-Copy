    longint timeout;
    initial begin
      $value$plusargs("TIMEOUT_ECE411=%d", timeout);
    end

    mem_itf_banked mem_itf(.*);
    dram_w_burst_frfcfs_controller mem(.itf(mem_itf));

    mon_itf #(.CHANNELS(8)) mon_itf(.*);
    monitor #(.CHANNELS(8)) monitor(.itf(mon_itf));

    cpu dut(
      .clk            (clk),
      .rst            (rst),

      .bmem_addr  (mem_itf.addr  ),
      .bmem_read  (mem_itf.read  ),
      .bmem_write (mem_itf.write ),
      .bmem_wdata (mem_itf.wdata ),
      .bmem_ready (mem_itf.ready ),
      .bmem_raddr (mem_itf.raddr ),
      .bmem_rdata (mem_itf.rdata ),
      .bmem_rvalid(mem_itf.rvalid)
    );

    `include "rvfi_reference.svh"

    import rv32i_types::*;
    longint unsigned num_alu, num_mul, num_div, num_br_overall, num_br, num_jal, num_jalr , num_cmp, num_mem, num_total;
    
    always @(posedge clk) begin : NUM_INSTRUCTIONS
      if(rst) begin
        num_alu   <= '0;
        num_mul   <= '0;
        num_div   <= '0;
        num_br_overall <= '0;
        num_br    <= '0;
        num_jal   <= '0;
        num_jalr  <= '0;
        num_cmp   <= '0;
        num_mem   <= '0;
        num_total <= '0;
      end
      else begin
        if(dut.monitor0_valid) begin
          num_total <= num_total + 64'd1;

          case (dut.monitor0_inst[6:0])
            op_lui, op_auipc: begin
              num_alu <= num_alu + 64'd1;
            end
            op_imm: begin
              if(dut.monitor0_inst[14:12] == slt || dut.monitor0_inst[14:12] == sltu)
                num_cmp <= num_cmp + 64'd1;
              else
                num_alu <= num_alu + 64'd1;
            end
            op_reg: begin
              if(dut.monitor0_inst[31:25] == mul_div_f7) begin
                if(dut.monitor0_inst[14] == 1'b0)
                  num_mul <= num_mul + 64'd1;
                else
                  num_div <= num_div + 64'd1;
              end
              else begin
                if(dut.monitor0_inst[14:12] == slt || dut.monitor0_inst[14:12] == sltu)
                  num_cmp <= num_cmp + 64'd1;
                else
                  num_alu <= num_alu + 64'd1;
              end
            end
            op_load, op_store: begin
              num_mem <= num_mem + 64'd1;
            end
            op_br: begin
              num_br_overall <= num_br_overall + 64'd1;
              num_br <= num_br + 64'd1;
            end
            op_jal: begin 
              num_br_overall <= num_br_overall + 64'd1;
              num_jal <= num_jal + 64'd1;
            end
            op_jalr: begin
              num_br_overall <= num_br_overall + 64'd1;
              num_jalr <= num_jalr + 64'd1;
            end
          endcase
        end

        if(dut.monitor1_valid) begin
          num_total <= num_total + 64'd1;

          case (dut.monitor1_inst[6:0])
            op_lui, op_auipc: begin
              num_alu <= num_alu + 64'd1;
            end
            op_imm: begin
              if(dut.monitor1_inst[14:12] == slt || dut.monitor1_inst[14:12] == sltu)
                num_cmp <= num_cmp + 64'd1;
              else
                num_alu <= num_alu + 64'd1;
            end
            op_reg: begin
              if(dut.monitor1_inst[31:25] == mul_div_f7) begin
                if(dut.monitor1_inst[14] == 1'b0)
                  num_mul <= num_mul + 64'd1;
                else
                  num_div <= num_div + 64'd1;
              end
              else begin
                if(dut.monitor1_inst[14:12] == slt || dut.monitor1_inst[14:12] == sltu)
                  num_cmp <= num_cmp + 64'd1;
                else
                  num_alu <= num_alu + 64'd1;
              end
            end
            op_load, op_store: begin
              num_mem <= num_mem + 64'd1;
            end
            op_br: begin
              num_br_overall <= num_br_overall + 64'd1;
              num_br <= num_br + 64'd1;
            end
            op_jal: begin 
              num_br_overall <= num_br_overall + 64'd1;
              num_jal <= num_jal + 64'd1;
            end
            op_jalr: begin
              num_br_overall <= num_br_overall + 64'd1;
              num_jalr <= num_jalr + 64'd1;
            end
          endcase
        end
      end
    end

    import cache_types::*;
    cache_state previous_dcache_fsm, current_dcache_fsm;
    int unsigned num_dcache_transactions, num_dcache_hits, num_dcache_misses;
    longint unsigned dcache_work_cycles, dcache_miss_cycles;

    always @(posedge clk) begin : DCACHE_TRANSACTIONS
      if(rst) begin
        previous_dcache_fsm     <= idle;
        current_dcache_fsm      <= idle;
        num_dcache_transactions <= 32'd0;
        num_dcache_hits         <= 32'd0;
        num_dcache_misses       <= 32'd0;

        dcache_work_cycles      <= 64'd0;
        dcache_miss_cycles      <= 64'd0;
      end
      else begin
        previous_dcache_fsm <= current_dcache_fsm;
        current_dcache_fsm  <= dut.cache.data_cache.fsm_current;
      end

      if(dut.cache.data_cache.fsm_current == idle && dut.cache.data_cache.fsm_next == idle)
        dcache_work_cycles <= dcache_work_cycles;
      else
        dcache_work_cycles <= dcache_work_cycles + 64'd1;

      if(dut.cache.data_cache.fsm_current == prewrite  ||
         dut.cache.data_cache.fsm_current == writeback ||
         dut.cache.data_cache.fsm_current == prealloc  ||
         dut.cache.data_cache.fsm_current == allocate  ||
         (dut.cache.data_cache.fsm_current == hit && dut.cache.data_cache.fsm_next != idle)
      ) begin
        dcache_miss_cycles <= dcache_miss_cycles + 64'd1;
      end

      if(current_dcache_fsm == hit && previous_dcache_fsm == idle)
        num_dcache_transactions <= num_dcache_transactions + 32'd1;

      if(current_dcache_fsm == idle && previous_dcache_fsm == hit)
        num_dcache_hits <= num_dcache_hits + 32'd1;

      if(current_dcache_fsm == idle && previous_dcache_fsm == allocate)
        num_dcache_misses <= num_dcache_misses + 32'd1;
    end

    // inst_dfp_state previous_idfp_fsm, current_idfp_fsm;
    // int unsigned num_icache_accepts, num_icache_hits, num_icache_misses, num_icache_short_misses;
    // longint unsigned icache_work_cycles, icache_miss_cycles, icache_short_miss_cycles;

    // bit icache_tried_to_read;

    // always @(posedge clk) begin
    //   if(rst) begin
    //     icache_tried_to_read <= 1'b0;
    //     num_icache_accepts   <= 32'd0;
    //   end
    //   else if(dut.cache.inst_cache.ufp_read) begin
    //     icache_tried_to_read <= 1'b1;
    //     num_icache_accepts   <= num_icache_accepts + 32'd1;
    //   end
    //   else if(icache_tried_to_read) begin
    //     icache_tried_to_read <= 1'b0;
    //   end
    // end

    // always @(posedge clk) begin : ICACHE_DFP
    //   if(rst) begin
    //     previous_idfp_fsm <= idfp_idle;
    //     current_idfp_fsm  <= idfp_idle;
    //   end
    //   else begin
    //     previous_idfp_fsm <= current_idfp_fsm;
    //     current_idfp_fsm  <= dut.cache.inst_cache.dfp_state;
    //   end
    // end

    // always @(posedge clk) begin : ICACHE_TRANSACTIONS
    //   if(rst) begin
    //     num_icache_hits         <= 32'd0;
    //     num_icache_misses       <= 32'd0;
    //     num_icache_short_misses <= 32'd0;
    //   end
    //   else if(icache_tried_to_read && dut.cache.inst_cache.ufp_resp) begin
    //     num_icache_hits <= num_icache_hits + 32'd1;
    //   end
    //   else if(icache_tried_to_read && !dut.cache.inst_cache.ufp_resp && dut.cache.inst_cache.dfp_transaction_in_progress.transaction_type == trans_next_line) begin
    //     num_icache_short_misses <= num_icache_short_misses + 32'd1;
    //   end
    //   else if(icache_tried_to_read && !dut.cache.inst_cache.ufp_resp && dut.cache.inst_cache.dfp_transaction_in_progress.transaction_type != trans_next_line) begin
    //     num_icache_misses <= num_icache_misses + 32'd1;
    //   end
    // end

    // always @(posedge clk) begin
    //   if(rst) begin
    //     icache_work_cycles <= 64'd0;
    //     icache_miss_cycles <= 64'd0;
    //     icache_short_miss_cycles <= 64'd0;
    //   end
    //   else if(dut.cache.inst_cache.dfp_state != idfp_idle && dut.cache.inst_cache.dfp_transaction_in_progress.transaction_type == trans_outstanding) begin
    //     icache_work_cycles <= icache_work_cycles + 64'd1;
    //     icache_miss_cycles <= icache_miss_cycles + 64'd1;
    //   end
    //   else if(dut.cache.inst_cache.dfp_state != idfp_idle && !(dut.cache.inst_cache.dfp_transaction_in_progress.transaction_type == trans_outstanding)) begin
    //     icache_work_cycles <= icache_work_cycles + 64'd1;
    //   end
    //   else if(icache_tried_to_read && dut.cache.inst_cache.ufp_resp) begin
    //     icache_work_cycles <= icache_work_cycles + 64'd1;
    //   end
    // end

    int unsigned num_pipeline_flushes;
    int unsigned num_br_mispredicts;
    int unsigned num_jalr_flushes;

    int unsigned num_nonret_jalrs;
    int unsigned num_nonret_flushes;

    always @(posedge clk) begin : BR_MISPREDICTS
      if(rst) begin
        num_pipeline_flushes <= '0;
        num_br_mispredicts   <= '0;
        num_jalr_flushes     <= '0;

        num_nonret_jalrs     <= '0;
        num_nonret_flushes   <= '0;
      end
      else if(dut.commit.commit_rob_status0 && !dut.commit.fl_full && !dut.branch_mispredict && !dut.rst && 
              dut.found_branch_mispredict && dut.commit_rob_output0.opcode == op_br) begin
        num_pipeline_flushes <= num_pipeline_flushes + 32'd1;
        num_br_mispredicts   <= num_br_mispredicts   + 32'd1;
      end
      else if(dut.commit.commit_rob_status0 && !dut.commit.fl_full && !dut.branch_mispredict && !dut.rst &&
              dut.found_branch_mispredict && dut.commit_rob_output0.opcode == op_jalr) begin
        num_pipeline_flushes <= num_pipeline_flushes + 32'd1;
        num_jalr_flushes     <= num_jalr_flushes     + 32'd1;

        if(!(dut.commit_rob_output0.rd == '0 && dut.commit_rob_output0.rs1_addr == 5'd1 &&
            dut.commit_rob_output0.instr[31:20] == '0 && !dut.found_branch_mispredict))
        begin
          num_nonret_jalrs   <= num_nonret_jalrs   + 32'd1;
          num_nonret_flushes <= num_nonret_flushes + 32'd1;
        end
      end
      else if(dut.commit.commit_rob_status0 && !dut.commit.fl_full && !dut.branch_mispredict && !dut.rst &&
              !dut.found_branch_mispredict && dut.commit_rob_output0.opcode == op_jalr) begin
        if(!(dut.commit_rob_output0.rd == '0 && dut.commit_rob_output0.rs1_addr == 5'd1 &&
            dut.commit_rob_output0.instr[31:20] == '0 && !dut.found_branch_mispredict))
        begin
          num_nonret_jalrs   <= num_nonret_jalrs   + 32'd1;
        end
      end
    end

    int unsigned num_predicted_rets;
    int unsigned num_ret_mispredicts;

    always @(posedge clk) begin
      if(rst) begin
        num_predicted_rets  <= '0;
        num_ret_mispredicts <= '0;
      end
      else if(dut.commit.commit_rob_status0 && !dut.commit.fl_full && !dut.branch_mispredict && !dut.rst &&
              dut.ras_mispredict) begin
        num_predicted_rets  <= num_predicted_rets  + 32'd1;
        num_ret_mispredicts <= num_ret_mispredicts + 32'd1;
      end
      else if(dut.commit.commit_rob_status0 && !dut.commit.fl_full && !dut.branch_mispredict && !dut.rst &&
              dut.commit.commit_rob_output0.is_jalr_predicted) begin
        num_predicted_rets  <= num_predicted_rets  + 32'd1;
      end
    end

    int unsigned num_push_jalrs;
    int unsigned num_push_jalrs_flushes;

    int unsigned num_push_jals;
    int unsigned num_push_jals_flushes;

    always @(posedge clk) begin
      if(rst) begin
        num_push_jalrs         <= '0;
        num_push_jalrs_flushes <= '0;
        num_push_jals         <= '0;
        num_push_jals_flushes <= '0;
      end
      else if(dut.commit.commit_rob_status0 && !dut.commit.fl_full && !dut.branch_mispredict && !dut.rst &&
              dut.commit.commit_rob_output0.is_jal_jalr_push && dut.commit.commit_rob_output0.opcode == op_jalr) begin
        num_push_jalrs <= num_push_jalrs + 32'd1;

        if(dut.commit.found_branch_mispredict)
          num_push_jalrs_flushes <= num_push_jalrs_flushes + 32'd1;
      end
      else if(dut.commit.commit_rob_status0 && !dut.commit.fl_full && !dut.branch_mispredict && !dut.rst &&
              dut.commit.commit_rob_output0.is_jal_jalr_push && dut.commit.commit_rob_output0.opcode == op_jal) begin
        num_push_jals <= num_push_jals + 32'd1;

        if(dut.commit.found_branch_mispredict)
          num_push_jals_flushes <= num_push_jals_flushes + 32'd1;
      end
    end

    longint unsigned total_cycles, mispredict_waste_cycles;
    bit flush_wasting;

    always @(posedge clk) begin
      if(rst)
        total_cycles <= '0;
      else
        total_cycles <= total_cycles + 64'd1;
    end

    always @(posedge clk) begin
      if(rst) begin
        mispredict_waste_cycles  <= '0;
        flush_wasting            <= 1'b0;
      end
      else if(flush_wasting && (dut.monitor0_valid || dut.monitor1_valid)) begin
        flush_wasting <= 1'b0;
      end
      else if(flush_wasting && !(dut.monitor0_valid || dut.monitor1_valid)) begin
        mispredict_waste_cycles <= mispredict_waste_cycles + 64'd1;
      end
      else if(dut.branch_mispredict) begin
        mispredict_waste_cycles <= mispredict_waste_cycles + 64'd1;
        flush_wasting <= 1'b1;
      end
    end

    longint unsigned fetch0, fetch1;
    longint unsigned commit0, commit1;
    always @(posedge clk) begin
      if(rst) begin
        fetch0  <= '0;
        fetch1  <= '0;
        commit0  <= '0;
        commit1  <= '0;
      end
      if (dut.fetch.instr0_valid && !dut.fetch.fetch_stall) fetch0 <= fetch0 + 'd1;
      if (dut.fetch.instr1_valid && !dut.fetch.fetch_stall) fetch1 <= fetch1 + 'd1;
      if (dut.monitor0_valid) commit0 <= commit0 + 'd1;
      if (dut.monitor1_valid) commit1 <= commit1 + 'd1;
    end

    always @(posedge clk) begin
      if (mon_itf.halt) begin
        $display("# ALU     Instructions: %0d  (%0.2f%%)", num_alu,         100.0 * num_alu         / num_total);
        $display("# MUL     Instructions: %0d  (%0.2f%%)", num_mul,         100.0 * num_mul         / num_total);
        $display("# DIV     Instructions: %0d  (%0.2f%%)", num_div,         100.0 * num_div         / num_total);
        $display("# BR      Instructions: %0d  (%0.2f%%)", num_br_overall,  100.0 * num_br_overall  / num_total);
        $display("# BRANCH  Instructions: %0d  (%0.2f%%)", num_br,          100.0 * num_br          / num_total);
        $display("# JALR    Instructions: %0d  (%0.2f%%)", num_jalr,        100.0 * num_jalr        / num_total);
        $display("# CMP     Instructions: %0d  (%0.2f%%)", num_cmp,         100.0 * num_cmp         / num_total);
        $display("# MEM     Instructions: %0d  (%0.2f%%)", num_mem,         100.0 * num_mem         / num_total);
        $display("======================================");
        $display("# dCache  Hits:     %0d  (%0.2f%%)", num_dcache_hits, 100.0 * num_dcache_hits / num_dcache_transactions);
        $display("# dCache  Misses:   %0d  (%0.2f%%)", num_dcache_misses, 100.0 * num_dcache_misses / num_dcache_transactions);
        $display("# dCache  Miss Time Waste (%0.2f%%)", 100.0 * dcache_miss_cycles / dcache_work_cycles);
        $display("======================================");
        // $display("# iCache  Hits:     %0d  (%0.2f%%)", num_icache_hits, 100.0 * num_icache_hits / num_icache_accepts);
        // $display("# iCache  Misses:   %0d  (%0.2f%%)", num_icache_misses, 100.0 * num_icache_misses / num_icache_accepts);
        // $display("# iCache  ShortM:   %0d  (%0.2f%%)", num_icache_short_misses, 100.0 * num_icache_short_misses / num_icache_accepts);
        // $display("# iCache  Miss Time Waste (%0.2f%%)", 100.0 * icache_miss_cycles / icache_work_cycles);
        $display("======================================");
        $display("# Pipeline Flushes:   %0d  (%0.2f%%)",  num_pipeline_flushes, 100.0 * num_pipeline_flushes / num_br_overall);
        $display("# Br Mispredicts:     %0d  (%0.2f%%)",  num_br_mispredicts,   100.0 * num_br_mispredicts   / num_br);
        $display("# JALR Mispredicts:   %0d  (%0.2f%%)",  num_jalr_flushes,     100.0 * num_jalr_flushes     / num_jalr);
        $display("# JALR %% of Flushes:  %0d  (%0.2f%%)", num_jalr_flushes,     100.0 * num_jalr_flushes     / num_pipeline_flushes);
        $display("======================================");
        $display("# Flush Time Waste: (%0.2f%%)", 100.0 * mispredict_waste_cycles / total_cycles);
        $display("# RET Mispredicts:   %0d  (%0.2f%%)",  num_ret_mispredicts, 100.0 * num_ret_mispredicts / num_predicted_rets);
        $display("# JALR NON-RET Mispredicts:   %0d  (%0.2f%%)",  num_nonret_flushes, 100.0 * num_nonret_flushes / num_nonret_jalrs);
        $display("# JAL PUSH Mispredicts:  %0d  (%0.2f%%)",  num_push_jals_flushes, 100.0 * num_push_jals_flushes / num_push_jals);
        $display("# JALR PUSH Mispredicts:  %0d  (%0.2f%%)",  num_push_jalrs_flushes, 100.0 * num_push_jalrs_flushes / num_push_jalrs);
        $display("======================================");
        $display("# Superscalar Fetch Percentage: (%0.2f%%)", 100.0 * fetch1 / fetch0);
        $display("# Superscalar Commit Percentage: (%0.2f%%)", 100.0 * commit1 / commit0);

        $finish;
      end
      if (timeout == 0) begin
        $error("TB Error: Timed out");
        $fatal;
      end
      if (mem_itf.error != 0 || mon_itf.error != 0) begin
        $fatal;
      end
      timeout <= timeout - 1;
    end

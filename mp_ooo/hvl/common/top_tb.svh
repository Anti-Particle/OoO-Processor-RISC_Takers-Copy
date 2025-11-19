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

    //int unsigned num_alu, num_mul, num_div, num_br, num_cmp, num_mem, num_total;

    //import rv32i_types::*;

    always @(posedge clk) begin
      // if(rst) begin
      //   num_alu   <= 0;
      //   num_mul   <= 0;
      //   num_div   <= 0;
      //   num_br    <= 0;
      //   num_cmp   <= 0;
      //   num_mem   <= 0;
      //   num_total <= 0;
      // end
      // else if(dut.monitor_valid) begin
      //   num_total <= num_total + 1;

      //   case (dut.monitor_inst[6:0])
      //     op_lui, op_auipc: begin
      //       num_alu <= num_alu + 1;
      //     end
      //     op_imm: begin
      //       if(dut.monitor_inst[14:12] == slt || dut.monitor_inst[14:12] == sltu)
      //         num_cmp <= num_cmp + 1;
      //       else
      //         num_alu <= num_alu + 1;
      //     end
      //     op_reg: begin
      //       if(dut.monitor_inst[31:25] == mul_div_f7) begin
      //         if(dut.monitor_inst[14] == 1'b0)
      //           num_mul <= num_mul + 1;
      //         else
      //           num_div <= num_div + 1;
      //       end
      //       else begin
      //         if(dut.monitor_inst[14:12] == slt || dut.monitor_inst[14:12] == sltu)
      //           num_cmp <= num_cmp + 1;
      //         else
      //           num_alu <= num_alu + 1;
      //       end
      //     end
      //     op_load, op_store: begin
      //       num_mem <= num_mem + 1;
      //     end
      //     op_br, op_jal, op_jalr: begin
      //       num_br <= num_br + 1;
      //     end
      //   endcase
      // end

      if (mon_itf.halt) begin
        // $display("# ALU     Instructions: %0d  (%0.2f%%)", num_alu, 100.0 * num_alu / num_total);
        // $display("# MUL     Instructions: %0d  (%0.2f%%)", num_mul, 100.0 * num_mul / num_total);
        // $display("# DIV     Instructions: %0d  (%0.2f%%)", num_div, 100.0 * num_div / num_total);
        // $display("# BR      Instructions: %0d  (%0.2f%%)", num_br,  100.0 * num_br  / num_total);
        // $display("# CMP     Instructions: %0d  (%0.2f%%)", num_cmp, 100.0 * num_cmp / num_total);
        // $display("# MEM     Instructions: %0d  (%0.2f%%)", num_mem, 100.0 * num_mem / num_total);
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

module ex_wb_bus
import rv32i_types::*;
(
  input logic clk,
  input logic rst,
  input logic branch_mispredict,
  input ex_wb_t      mul1_wb_out,
  input ex_wb_t      br1_wb_out,
  input ex_wb_t      div1_wb_out,
  input ex_wb_t      alu1_wb_out0,
  input ex_wb_t      alu1_wb_out1,
  input ex_wb_t      mem1_wb_out,

  input logic committing_dmem_write,
  
  output ex_wb_t     ex_wb_reg_next0,
  output ex_wb_t     ex_wb_reg_next1,
  output logic       stall_branch,
  output logic       stall_div,
  output logic       stall_alu0,
  output logic       stall_alu1,
  output logic       stall_mem,
  output logic       stall_mul
);

// Made decision on order of priority for funct units
// 1. Mult
// 2. Branch
// 3. Memory
// 4. ALU

  logic mem_taken;
  logic br_taken;
  logic div_taken;
  logic mul_taken;
  logic alu0_taken;
  logic alu1_taken;  

  logic alu1_was_stalled;
  logic alu0_was_stalled;

  always_ff @(posedge clk) begin
    if(rst || branch_mispredict) begin
        alu0_was_stalled <= '0;
        alu1_was_stalled <= '0;
    end
    else begin
        if(stall_alu0) begin
            alu0_was_stalled <= 1'b1;
        end
        else
            alu0_was_stalled <= 1'b0;

        if(stall_alu1) begin
            alu1_was_stalled <= 1'b1;
        end
        else
            alu1_was_stalled <= 1'b0;
    end
  end

  always_comb begin
    ex_wb_reg_next0 = '0;
    ex_wb_reg_next1 = '0;
    stall_branch = '0;
    stall_div = '0;
    stall_alu0 = '0;
    stall_alu1 = '0;
    stall_mem = '0;
    stall_mul = '0;

    mem_taken = '0;
    br_taken = '0;
    div_taken = '0;
    mul_taken = '0;
    alu0_taken = '0;
    alu1_taken = '0;

    // First cdb
    if(mem1_wb_out.valid && !committing_dmem_write) begin
        ex_wb_reg_next0 = mem1_wb_out;
        mem_taken = 1'b1;
        if(br1_wb_out.valid) begin
            stall_branch = 1'b1;
        end
        if(div1_wb_out.valid) begin
            stall_div = 1'b1;
        end
        if(alu1_wb_out0.valid) begin
            stall_alu0 = 1'b1;
        end
        if(alu1_wb_out1.valid) begin
            stall_alu1 = 1'b1;
        end
        if(mul1_wb_out.valid) begin
            stall_mul = 1'b1;
        end
    end
    else if(mul1_wb_out.valid) begin
        ex_wb_reg_next0 = mul1_wb_out;
        mul_taken = 1'b1;
        ex_wb_reg_next0.branch_taken = '0;
        if(br1_wb_out.valid) begin
            stall_branch = 1'b1;
        end
        if(div1_wb_out.valid) begin
            stall_div = 1'b1;
        end
        if(alu1_wb_out0.valid) begin
            stall_alu0 = 1'b1;
        end
        if(alu1_wb_out1.valid) begin
            stall_alu1 = 1'b1;
        end
    end
    else if(br1_wb_out.valid) begin
        ex_wb_reg_next0 = br1_wb_out;
        br_taken = 1'b1;
        if(div1_wb_out.valid) begin
            stall_div = 1'b1;
        end
        if(alu1_wb_out0.valid) begin
            stall_alu0 = 1'b1;
        end
        if(alu1_wb_out1.valid) begin
            stall_alu1 = 1'b1;
        end
    end
    else if(div1_wb_out.valid) begin
        ex_wb_reg_next0 = div1_wb_out;
        div_taken = 1'b1;
        ex_wb_reg_next0.branch_taken = '0;
        if(alu1_wb_out0.valid) begin
            stall_alu0 = 1'b1;
        end
        if(alu1_wb_out1.valid) begin
            stall_alu1 = 1'b1;
        end
    end
    else if(alu1_wb_out0.valid) begin
        if(alu1_was_stalled && !alu0_was_stalled && alu1_wb_out1.valid) begin
            ex_wb_reg_next0 = alu1_wb_out1;
            alu1_taken = 1'b1;
            stall_alu0 = 1'b1;
            stall_alu1 = 1'b0;
        end
        else begin
            ex_wb_reg_next0 = alu1_wb_out0;
            alu0_taken = 1'b1;
            ex_wb_reg_next0.branch_taken = '0;
            if(alu1_wb_out1.valid) begin
                stall_alu1 = 1'b1;
            end
        end
    end
    else if(alu1_wb_out1.valid) begin
            ex_wb_reg_next1 = alu1_wb_out1;
            ex_wb_reg_next1.branch_taken = '0;
            alu1_taken = 1'b1;
    end

    // Second cdb
    if(ex_wb_reg_next0.valid) begin
        if(mul1_wb_out.valid && !mul_taken) begin
            ex_wb_reg_next1 = mul1_wb_out;
            ex_wb_reg_next1.branch_taken = '0;
            stall_mul = '0;
            if(br1_wb_out.valid) begin
                stall_branch = 1'b1;
            end
            if(div1_wb_out.valid) begin
                stall_div = 1'b1;
            end
            if(alu1_wb_out0.valid) begin
                stall_alu0 = 1'b1;
            end
            if(alu1_wb_out1.valid && !alu1_taken) begin
                stall_alu1 = 1'b1;
            end
        end
        else if(br1_wb_out.valid && !br_taken) begin
            ex_wb_reg_next1 = br1_wb_out;
            br_taken = 1'b1;
            stall_branch = '0;
            if(div1_wb_out.valid) begin
                stall_div = 1'b1;
            end
            if(alu1_wb_out0.valid) begin
                stall_alu0 = 1'b1;
            end
            if(alu1_wb_out1.valid && !alu1_taken) begin
                stall_alu1 = 1'b1;
            end
        end
        else if(div1_wb_out.valid && !div_taken) begin
            div_taken = 1'b1;
            stall_div = '0;
            ex_wb_reg_next1 = div1_wb_out;
            ex_wb_reg_next1.branch_taken = '0;
            if(alu1_wb_out0.valid) begin
                stall_alu0 = 1'b1;
            end
            if(alu1_wb_out1.valid && !alu1_taken) begin
                stall_alu1 = 1'b1;
            end
        end
        else if(alu1_wb_out0.valid && !alu0_taken) begin
            ex_wb_reg_next1 = alu1_wb_out0;
            alu0_taken = 1'b1;
            stall_alu0 = 1'b0;
            ex_wb_reg_next1.branch_taken = '0;
            if(alu1_wb_out1.valid && !alu1_taken) begin
                stall_alu1 = 1'b1;
            end
        end
        else if(alu1_wb_out1.valid && !alu1_taken) begin
            ex_wb_reg_next1 = alu1_wb_out1;
            ex_wb_reg_next1.branch_taken = '0;
        end
    end
  end
    
endmodule : ex_wb_bus

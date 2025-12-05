module ex_wb_bus
import rv32i_types::*;
(
  input ex_wb_t      mul1_wb_out,
  input ex_wb_t      br1_wb_out,
  input ex_wb_t      div1_wb_out,
  input ex_wb_t      alu1_wb_out,
  input ex_wb_t      mem1_wb_out,

  input logic committing_dmem_write,
  
  output ex_wb_t     ex_wb_reg_next,
  output logic       stall_branch,
  output logic       stall_div,
  output logic       stall_alu,
  output logic       stall_mem,
  output logic       stall_mul
);

// Made decision on order of priority for funct units
// 1. Mult
// 2. Branch
// 3. Memory
// 4. ALU

  always_comb begin
    ex_wb_reg_next = '0;
    stall_branch = '0;
    stall_div = '0;
    stall_alu = '0;
    stall_mem = '0;
    stall_mul = '0;
    if(mem1_wb_out.valid && !committing_dmem_write) begin
        ex_wb_reg_next = mem1_wb_out;
        if(br1_wb_out.valid) begin
            stall_branch = 1'b1;
        end
        if(div1_wb_out.valid) begin
            stall_div = 1'b1;
        end
        if(alu1_wb_out.valid) begin
            stall_alu = 1'b1;
        end
        if(mul1_wb_out.valid) begin
            stall_mul = 1'b1;
        end
    end
    else if(mul1_wb_out.valid) begin
        ex_wb_reg_next = mul1_wb_out;
        ex_wb_reg_next.branch_taken = '0;
        if(br1_wb_out.valid) begin
            stall_branch = 1'b1;
        end
        if(div1_wb_out.valid) begin
            stall_div = 1'b1;
        end
        if(alu1_wb_out.valid) begin
            stall_alu = 1'b1;
        end
    end
    else if(br1_wb_out.valid) begin
        ex_wb_reg_next = br1_wb_out;
        if(div1_wb_out.valid) begin
            stall_div = 1'b1;
        end
        if(alu1_wb_out.valid) begin
            stall_alu = 1'b1;
        end
    end
    else if(div1_wb_out.valid) begin
        ex_wb_reg_next = div1_wb_out;
        ex_wb_reg_next.branch_taken = '0;
        if(alu1_wb_out.valid) begin
            stall_alu = 1'b1;
        end
    end
    else if(alu1_wb_out.valid) begin
        ex_wb_reg_next = alu1_wb_out;
        ex_wb_reg_next.branch_taken = '0;
    end
    end
endmodule : ex_wb_bus

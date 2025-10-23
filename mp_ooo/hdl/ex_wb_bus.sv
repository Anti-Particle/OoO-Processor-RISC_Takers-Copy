module ex_wb_bus
import rv32i_types::*;
(
  input ex_wb_t      mult_out,
  input ex_wb_t      branch_out,
  input ex_wb_t      mem_out,
  input ex_wb_t      alu_out,
  
  output ex_wb_t     ex_wb_reg_next,
  output logic       stall_branch,
  output logic       stall_mem,
  output logic       stall_alu
);

// Made decision on order of priority for funct units
// 1. Mult
// 2. Branch
// 3. Memory
// 4. ALU

  always_comb begin
    ex_wb_reg_next = '0;
    stall_branch = '0;
    stall_mem = '0;
    stall_alu = '0;
    if(mult_out.valid) begin
        ex_wb_reg_next = mult_out;
        if(branch_out.valid) begin
            stall_branch = 1'b1;
        end
        if(mem_out.valid) begin
            stall_mem = 1'b1;
        end
        if(alu_out.valid) begin
            stall_alu = 1'b1;
        end
    end
    else if(branch_out.valid) begin
        ex_wb_reg_next = branch_out;
        if(mem_out.valid) begin
            stall_mem = 1'b1;
        end
        if(alu_out.valid) begin
            stall_alu = 1'b1;
        end
    end
    else if(mem_out.valid) begin
        ex_wb_reg_next = mem_out;
        if(alu_out.valid) begin
            stall_alu = 1'b1;
        end
    end
    else if(alu_out.valid) begin
        ex_wb_reg_next = alu_out;
    end
    end
endmodule : ex_wb_bus
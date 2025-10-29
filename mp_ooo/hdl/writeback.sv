module writeback
import rv32i_types::*;
import centralized_params::*;
(
  input ex_wb_t      ex_wb_reg,
  
  output logic [ROB_ADDR_WIDTH-1:0] wb_rob_index,  
  output logic wb_rob_status,
  output logic [PADDR_WIDTH-1:0] wb_rd_paddr,
  output logic [31:0] wb_rd_data,
  output logic wb_rd_status
);

  always_comb begin
    wb_rob_index = '0;
    wb_rob_status = '0;
    wb_rd_paddr = '0;
    wb_rd_data = '0;
    wb_rd_status = '0;
    if(ex_wb_reg.valid) begin
        wb_rob_index = ex_wb_reg.rob_index;
        wb_rob_status = 1'b1;
        wb_rd_paddr = ex_wb_reg.pdest;
        wb_rd_data = ex_wb_reg.rd_v;
        wb_rd_status = 1'b1;
    end
  end
endmodule : writeback
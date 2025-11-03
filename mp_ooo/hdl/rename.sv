module rename
import rv32i_types::*;
import centralized_params::*;
(   
    input id_rn_t decode_reg,   // comes from decode
    input  logic [PADDR_WIDTH-1:0] free_reg,    // From Free List
    input logic rob_rn_stall,
    input logic fl_rn_stall,
    input logic issue_stall,
    output logic re,            // To Free List
    output logic [4:0] rs1_s, rs2_s, // To RAT
    output logic [4:0] rd_s,
    output logic [PADDR_WIDTH-1:0] prd_s,        // To RAT
    output logic RAT_we,                // To RAT
    input logic [PADDR_WIDTH-1:0] pr1_s, pr2_s,     // From RAT
    input logic pr1_r, pr2_r,
    output rn_is_t rename_reg,   // To Dispatch
    output logic rob_wenable,        // To ROB
    output rob_type rob_wdata,       // To ROB
    input logic [ROB_ADDR_WIDTH - 1:0] rn_rob_index,
    input logic ex_wb_status,
    input logic [4:0] ex_wb_rd
);

always_comb begin
    re = '0;
    prd_s = '0;
    rs1_s = '0;
    rs2_s = '0;
    rd_s = '0;
    rename_reg = '0;
    rob_wenable = '0;
    rob_wdata = '0;
    RAT_we = '0;
    if(!rob_rn_stall && decode_reg.valid && !issue_stall) begin
    // To Free List
        re = (decode_reg.opcode != op_br && decode_reg.opcode != op_store && decode_reg.rd != '0) ? decode_reg.valid : 1'b0;
        // if could pop off free list
        if(!fl_rn_stall) begin
            // To RAT
            if(decode_reg.rd == '0) begin
                prd_s = '0;
                rename_reg.pdest = '0;
                rename_reg.pdest_ready = 1'b1;
            end
            else begin
            prd_s = free_reg;
            rename_reg.pdest = free_reg;
            rename_reg.pdest_ready = 1'b0;      // Not ready until writeback?
            end
            RAT_we = (decode_reg.opcode != op_br && decode_reg.opcode != op_store) ? decode_reg.valid : 1'b0;
            rs1_s = decode_reg.rs1;
            rs2_s = decode_reg.rs2;
            rd_s = decode_reg.rd;

            // To Dispatch
            rename_reg.valid = decode_reg.valid;
            rename_reg.opcode = decode_reg.opcode;
            rename_reg.pc = decode_reg.pc;
            rename_reg.instr = decode_reg.instr;
            rename_reg.imm = decode_reg.imm;
            rename_reg.funct3 = decode_reg.funct3;
            rename_reg.funct7 = decode_reg.funct7;
            rename_reg.paddr1 = pr1_s;
            rename_reg.paddr2 = pr2_s;
            
            
            rename_reg.paddr1_ready = pr1_r;
            if(pr1_s == '0) begin
                rename_reg.paddr1_ready = 1'b1;
            end
            else if (decode_reg.opcode == op_lui || decode_reg.opcode == op_auipc) begin
                rename_reg.paddr1_ready = 1'b1;
            end
            // forwarding logic
            else if(ex_wb_status && ex_wb_rd == decode_reg.rs1) begin
                rename_reg.paddr1_ready = 1'b1;
            end
            rename_reg.paddr2_ready = pr2_r;
            if(pr2_s == '0) begin
                rename_reg.paddr2_ready = 1'b1;
            end
            else if (decode_reg.opcode == op_lui || decode_reg.opcode == op_auipc) begin
                rename_reg.paddr2_ready = 1'b1;
            end
            else if(ex_wb_status && ex_wb_rd == decode_reg.rs2) begin
                rename_reg.paddr2_ready = 1'b1;
            end

            rename_reg.rd = decode_reg.rd;
            rename_reg.rs1 = decode_reg.rs1;
            rename_reg.rs2 = decode_reg.rs2;

            rename_reg.rob_index = rn_rob_index;

            rename_reg.order = decode_reg.order;
            rename_reg.pc_next = decode_reg.pc_next;

            rob_wenable = 1'b1;
            rob_wdata.commit = 1'b0;
            rob_wdata.index = rn_rob_index;
            rob_wdata.valid = 1'b1;
            rob_wdata.opcode = decode_reg.opcode;
            rob_wdata.pdest = rename_reg.pdest;
            rob_wdata.rd = decode_reg.rd;
            rob_wdata.br_pred = 1'b0;       // Maybe set later
            rob_wdata.br_result = 1'b0; // Maybe set later
        end
    end
end


endmodule
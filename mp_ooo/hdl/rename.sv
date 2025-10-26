module rename
import rv32i_types::*;
(   
    input id_rn_t decode_reg,   // comes from decode
    input  logic [6:0] free_reg,    // From Free List
    output logic re,            // To Free List
    output logic [4:0] rs1_s, rs2_s, // To RAT
    output logic [5:0] prd_s,        // To RAT
    output logic RAT_we,                // To RAT
    input logic [5:0] pr1_s, pr2_s,     // From RAT
    input logic pr1_r, pr2_r,
    output rn_is_t rename_reg   // To Dispatch
);

// To Free List
assign re = (decode_reg.opcode != op_br && decode_reg.opcode != op_store) ? decode_reg.valid : 1'b0;

// To RAT
assign prd_s = free_reg;
assign RAT_we = (decode_reg.opcode != op_br && decode_reg.opcode != op_store) ? decode_reg.valid : 1'b0;
assign rs1_s = decode_reg.rs1;
assign rs2_s = decode_reg.rs2;

// To Dispatch
assign rename_reg.valid = decode_reg.valid;
assign rename_reg.opcode = decode_reg.opcode;
assign rename_reg.pc = decode_reg.pc;
assign rename_reg.instr = decode_reg.instr;
assign rename_reg.imm = decode_reg.imm;
assign rename_reg.funct3 = decode_reg.funct3;
assign rename_reg.funct7 = decode_reg.funct7;
assign rename_reg.pdest = free_reg;
assign rename_reg.paddr1 = pr1_s;
assign rename_reg.paddr2 = pr2_s;

assign rename_reg.pdest_ready = free_reg;
assign rename_reg.paddr1_ready = pr1_r;
assign rename_reg.paddr2_ready = pr2_r;

assign rename_reg.rd = decode_reg.rd;
assign rename_reg.rs1 = decode_reg.rs1;
assign rename_reg.rs2 = decode_reg.rs2;

endmodule
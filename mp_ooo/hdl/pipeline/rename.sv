module rename
import rv32i_types::*;
import centralized_params::*;
(   
    input id_rn_t decode_reg0,   // comes from decode
    input id_rn_t decode_reg1,
    input  logic [PADDR_WIDTH-1:0] free_reg0,    // From Free List
    input  logic [PADDR_WIDTH-1:0] free_reg1,
    input logic rob_rn_stall,
    input logic fl_rn_stall,
    input logic fl_almost_empty,
    input logic issue_stall,
    output logic re0,            // To Free List
    output logic re1,
    output logic [4:0] rs1_s0, rs2_s0, // To RAT
    output logic [4:0] rs1_s1, rs2_s1,
    output logic [4:0] rd_s0,
    output logic [4:0] rd_s1,
    output logic [PADDR_WIDTH-1:0] prd_s0,        // To RAT
    output logic [PADDR_WIDTH-1:0] prd_s1,
    output logic RAT_we0,                // To RAT
    output logic RAT_we1, 
    input logic [PADDR_WIDTH-1:0] pr1_s0, pr2_s0,     // From RAT
    input logic [PADDR_WIDTH-1:0] pr1_s1, pr2_s1,
    input logic pr1_r0, pr2_r0,
    input logic pr1_r1, pr2_r1,
    output rn_is_t rename_reg0,   // To Dispatch
    output rn_is_t rename_reg1,
    input logic rob_almost_full,
    output logic rob_wenable0,        // To ROB
    output rob_type rob_wdata0,       // To ROB
    output logic rob_wenable1,        // To ROB
    output rob_type rob_wdata1,       // To ROB
    input logic [ROB_ADDR_WIDTH - 1:0] rn_rob_index0,
    input logic [ROB_ADDR_WIDTH - 1:0] rn_rob_index1,
    input logic ex_wb_status0,
    input logic [PADDR_WIDTH-1:0] ex_wb_paddr0,
    input logic ex_wb_status1,
    input logic [PADDR_WIDTH-1:0] ex_wb_paddr1,
    input logic ex_wb_status2,
    input logic [PADDR_WIDTH-1:0] ex_wb_paddr2,
    input logic ex_wb_status3,
    input logic [PADDR_WIDTH-1:0] ex_wb_paddr3,
    input logic ex_wb_status4,
    input logic [PADDR_WIDTH-1:0] ex_wb_paddr4,
    input logic ex_wb_status5,
    input logic [PADDR_WIDTH-1:0] ex_wb_paddr5
);

always_comb begin
    re0 = '0;
    prd_s0 = '0;
    rs1_s0 = '0;
    rs2_s0 = '0;
    rd_s0 = '0;
    rename_reg0 = '0;
    rob_wenable0 = '0;
    rob_wdata0 = '0;
    RAT_we0 = '0;

    re1 = '0;
    prd_s1 = '0;
    rs1_s1 = '0;
    rs2_s1 = '0;
    rd_s1 = '0;
    rename_reg1 = '0;
    rob_wenable1 = '0;
    rob_wdata1 = '0;
    RAT_we1 = '0;

    if(!rob_rn_stall && decode_reg0.valid && !issue_stall) begin
    // To Free List
        //re = (decode_reg.opcode != op_br && decode_reg.opcode != op_store) ? decode_reg.valid : 1'b0;
        // if could pop off free list

        // Instruction 0

        if(!fl_rn_stall && !rob_almost_full && !fl_almost_empty) begin
            // To RAT
            re0 = 1'b1;
            prd_s0 = free_reg0;
            rename_reg0.pdest = free_reg0;
            rename_reg0.pdest_ready = 1'b0;      // Not ready until writeback?
            //RAT_we = (decode_reg.opcode != op_br && decode_reg.opcode != op_store) ? decode_reg.valid : 1'b0;
            RAT_we0 = decode_reg0.valid;
            rs1_s0 = decode_reg0.rs1;
            rs2_s0 = decode_reg0.rs2;
            rd_s0 = decode_reg0.rd;

            // To Dispatch
            rename_reg0.valid = decode_reg0.valid;
            rename_reg0.opcode = decode_reg0.opcode;
            rename_reg0.pc = decode_reg0.pc;
            rename_reg0.instr = decode_reg0.instr;
            rename_reg0.imm = decode_reg0.imm;
            rename_reg0.funct3 = decode_reg0.funct3;
            rename_reg0.funct7 = decode_reg0.funct7;
            rename_reg0.paddr1 = pr1_s0;
            rename_reg0.paddr2 = pr2_s0;
            rename_reg0.branch_prediction = decode_reg0.branch_prediction;
            
            
            rename_reg0.paddr1_ready = pr1_r0;
            if (decode_reg0.opcode == op_lui || decode_reg0.opcode == op_auipc) begin
                rename_reg0.paddr1_ready = 1'b1;
            end
            // forwarding logic
            else if(ex_wb_status0 && ex_wb_paddr0 == pr1_s0) begin
                rename_reg0.paddr1_ready = 1'b1;
            end
            else if(ex_wb_status1 && ex_wb_paddr1 == pr1_s0) begin
                rename_reg0.paddr1_ready = 1'b1;
            end
            else if(ex_wb_status2 && ex_wb_paddr2 == pr1_s0) begin
                rename_reg0.paddr1_ready = 1'b1;
            end
            else if(ex_wb_status3 && ex_wb_paddr3 == pr1_s0) begin
                rename_reg0.paddr1_ready = 1'b1;
            end
            else if(ex_wb_status4 && ex_wb_paddr4 == pr1_s0) begin
                rename_reg0.paddr1_ready = 1'b1;
            end
            else if(ex_wb_status5 && ex_wb_paddr5 == pr1_s0) begin
                rename_reg0.paddr1_ready = 1'b1;
            end
            rename_reg0.paddr2_ready = pr2_r0;
            if (decode_reg0.opcode == op_lui || decode_reg0.opcode == op_auipc) begin
                rename_reg0.paddr2_ready = 1'b1;
            end
            else if(ex_wb_status0 && ex_wb_paddr0 == pr2_s0) begin
                rename_reg0.paddr2_ready = 1'b1;
            end
            else if(ex_wb_status1 && ex_wb_paddr1 == pr2_s0) begin
                rename_reg0.paddr2_ready = 1'b1;
            end
            else if(ex_wb_status2 && ex_wb_paddr2 == pr2_s0) begin
                rename_reg0.paddr2_ready = 1'b1;
            end
            else if(ex_wb_status3 && ex_wb_paddr3 == pr2_s0) begin
                rename_reg0.paddr2_ready = 1'b1;
            end
            else if(ex_wb_status4 && ex_wb_paddr4 == pr2_s0) begin
                rename_reg0.paddr2_ready = 1'b1;
            end
            else if(ex_wb_status5 && ex_wb_paddr5 == pr2_s0) begin
                rename_reg0.paddr2_ready = 1'b1;
            end

            rename_reg0.rd = decode_reg0.rd;
            rename_reg0.rs1 = decode_reg0.rs1;
            rename_reg0.rs2 = decode_reg0.rs2;

            rename_reg0.rob_index = rn_rob_index0;

            rename_reg0.order = decode_reg0.order;
            rename_reg0.pc_next = decode_reg0.pc_next;

            rob_wenable0 = 1'b1;
            rob_wdata0.commit = 1'b0;
            rob_wdata0.index = rn_rob_index0;
            rob_wdata0.valid = 1'b1;
            rob_wdata0.opcode = decode_reg0.opcode;
            rob_wdata0.pdest = rename_reg0.pdest;
            rob_wdata0.rd = decode_reg0.rd;
            rob_wdata0.br_pred = 1'b0;       // Maybe set later
            rob_wdata0.br_result = 1'b0; // Maybe set later

            // Instruction 1 (if fl not almost empty)
            if(!rob_almost_full && !fl_almost_empty && decode_reg1.valid) begin
                re1 = 1'b1;
                prd_s1 = free_reg1;
                rename_reg1.pdest = free_reg1;
                rename_reg1.pdest_ready = 1'b0;      // Not ready until writeback?
                //RAT_we = (decode_reg.opcode != op_br && decode_reg.opcode != op_store) ? decode_reg.valid : 1'b0;
                RAT_we1 = decode_reg1.valid;
                rs1_s1 = decode_reg1.rs1;
                rs2_s1 = decode_reg1.rs2;
                rd_s1 = decode_reg1.rd;

                // To Dispatch
                rename_reg1.valid = decode_reg1.valid;
                rename_reg1.opcode = decode_reg1.opcode;
                rename_reg1.pc = decode_reg1.pc;
                rename_reg1.instr = decode_reg1.instr;
                rename_reg1.imm = decode_reg1.imm;
                rename_reg1.funct3 = decode_reg1.funct3;
                rename_reg1.funct7 = decode_reg1.funct7;
                rename_reg1.branch_prediction = decode_reg1.branch_prediction;
                if(decode_reg1.rs1 == decode_reg0.rd) begin
                    rename_reg1.paddr1 = rename_reg0.pdest;
                end
                else begin
                    rename_reg1.paddr1 = pr1_s1;
                end
                if(decode_reg1.rs2 == decode_reg0.rd) begin
                    rename_reg1.paddr2 = rename_reg0.pdest;
                end
                else begin
                    rename_reg1.paddr2 = pr2_s1;
                end
                
                if(decode_reg1.rs1 == '0) begin
                    rename_reg1.paddr1_ready = 1'b1;
                end
                else if(decode_reg1.rs1 == decode_reg0.rd) begin
                    rename_reg1.paddr1_ready = '0;
                end
                else begin
                    rename_reg1.paddr1_ready = pr1_r1;
                    if (decode_reg1.opcode == op_lui || decode_reg1.opcode == op_auipc) begin
                        rename_reg1.paddr1_ready = 1'b1;
                    end
                    // forwarding logic
                    else if(ex_wb_status0 && ex_wb_paddr0 == rename_reg1.paddr1) begin
                        rename_reg1.paddr1_ready = 1'b1;
                    end
                    else if(ex_wb_status1 && ex_wb_paddr1 == rename_reg1.paddr1) begin
                        rename_reg1.paddr1_ready = 1'b1;
                    end
                    else if(ex_wb_status2 && ex_wb_paddr2 == rename_reg1.paddr1) begin
                        rename_reg1.paddr1_ready = 1'b1;
                    end
                    else if(ex_wb_status3 && ex_wb_paddr3 == rename_reg1.paddr1) begin
                        rename_reg1.paddr1_ready = 1'b1;
                    end
                    else if(ex_wb_status4 && ex_wb_paddr4 == rename_reg1.paddr1) begin
                        rename_reg1.paddr1_ready = 1'b1;
                    end
                    else if(ex_wb_status5 && ex_wb_paddr5 == rename_reg1.paddr1) begin
                        rename_reg1.paddr1_ready = 1'b1;
                    end
                end
                if(decode_reg1.rs2 == '0) begin
                    rename_reg1.paddr2_ready = 1'b1;
                end
                else if(decode_reg1.rs2 == decode_reg0.rd) begin
                    rename_reg1.paddr2_ready = '0;
                end
                else begin
                rename_reg1.paddr2_ready = pr2_r1;
                    if (decode_reg1.opcode == op_lui || decode_reg1.opcode == op_auipc) begin
                        rename_reg1.paddr2_ready = 1'b1;
                    end
                    else if(ex_wb_status0 && ex_wb_paddr0 == rename_reg1.paddr2) begin
                        rename_reg1.paddr2_ready = 1'b1;
                    end
                    else if(ex_wb_status1 && ex_wb_paddr1 == rename_reg1.paddr2) begin
                        rename_reg1.paddr2_ready = 1'b1;
                    end
                    else if(ex_wb_status2 && ex_wb_paddr2 == rename_reg1.paddr2) begin
                        rename_reg1.paddr2_ready = 1'b1;
                    end
                    else if(ex_wb_status3 && ex_wb_paddr3 == rename_reg1.paddr2) begin
                        rename_reg1.paddr2_ready = 1'b1;
                    end
                    else if(ex_wb_status4 && ex_wb_paddr4 == rename_reg1.paddr2) begin
                        rename_reg1.paddr2_ready = 1'b1;
                    end
                    else if(ex_wb_status5 && ex_wb_paddr5 == rename_reg1.paddr2) begin
                        rename_reg1.paddr2_ready = 1'b1;
                    end
                end
                rename_reg1.rd = decode_reg1.rd;
                rename_reg1.rs1 = decode_reg1.rs1;
                rename_reg1.rs2 = decode_reg1.rs2;

                rename_reg1.rob_index = rn_rob_index1;

                rename_reg1.order = decode_reg1.order;
                rename_reg1.pc_next = decode_reg1.pc_next;

                rob_wenable1 = 1'b1;
                rob_wdata1.commit = 1'b0;
                rob_wdata1.index = rn_rob_index1;
                rob_wdata1.valid = 1'b1;
                rob_wdata1.opcode = decode_reg1.opcode;
                rob_wdata1.pdest = rename_reg1.pdest;
                rob_wdata1.rd = decode_reg1.rd;
                rob_wdata1.br_pred = 1'b0;       // Maybe set later
                rob_wdata1.br_result = 1'b0; // Maybe set later
            end
        end
    end
end


endmodule

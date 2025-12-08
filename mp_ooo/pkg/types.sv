package predictor_types;

  typedef enum logic [1:0] {
    strongly_not_taken = 2'b00,
    weakly_not_taken   = 2'b01,
    weakly_taken       = 2'b10,
    strongly_taken     = 2'b11
  } fsm_predictor_state;

  typedef enum logic [1:0] {
    predictor_idle      = 2'b00,
    predictor_resolved  = 2'b01,
    predictor_writeback = 2'b10
  } predictor_writecycle_state;

  typedef struct packed {
    logic         valid;
    logic [31:10] pc_tag;
    logic [31:0]  target_pc;
  } btb_entry_t;

endpackage

package cache_types;

  typedef enum logic [2:0] {
    idle      = 3'b000,
    hit       = 3'b001,
    prewrite  = 3'b010,
    writeback = 3'b011,
    prealloc  = 3'b100,
    allocate  = 3'b101
  } cache_state;

  typedef enum logic [1:0] {
    trans_none          = 2'b00,
    trans_outstanding   = 2'b01,
    trans_next_line     = 2'b10,
    trans_stream_buffer = 2'b11
  } inst_dfp_transaction_type;

  typedef struct packed {
    logic        valid;
    logic [31:0] addr;
    inst_dfp_transaction_type transaction_type;
  } inst_mshr_entry_t;

  typedef enum logic [1:0] {
    idfp_idle      = 2'b00,
    idfp_prealloc  = 2'b01,
    idfp_allocate  = 2'b10
  } inst_dfp_state;

  typedef struct packed {
    logic        valid;
    logic        already_in_cache;
    logic [31:0] addr;
    logic        read;
    logic        write;
    logic [31:0] wdata;
    logic [31:0] arrived_rdata;
    logic [3:0]  rmask;
    logic [3:0]  wmask;
    logic [1:0]  lsq_id;
  } data_mshr_entry_t;

  typedef enum logic [2:0] {
    ddfp_idle      = 3'b000,
    ddfp_prewrite  = 3'b001,
    ddfp_writeback = 3'b010,
    ddfp_prealloc  = 3'b011,
    ddfp_allocate  = 3'b100
  } data_dfp_state;

endpackage : cache_types

package bram_types;

    typedef enum logic [3:0] {
      idle    = 4'b0000,
      read0   = 4'b0001,
      read1   = 4'b0010,
      read2   = 4'b0011,
      read3   = 4'b0100,
      read4   = 4'b0101,
      write0  = 4'b0110,
      write1  = 4'b0111,
      write2  = 4'b1000,
      write3  = 4'b1001
    } bram_serdes_state;

    typedef enum logic [1:0] {
      serdes_write0 = 2'b00,
      serdes_write1 = 2'b01,
      serdes_write2 = 2'b10,
      serdes_write3 = 2'b11
    } serdes_write_state;

    typedef enum logic [1:0] {
      serdes_read0 = 2'b00,
      serdes_read1 = 2'b01,
      serdes_read2 = 2'b10,
      serdes_read3 = 2'b11
    } serdes_read_state;

    typedef enum logic [1:0] {
      type_inv  = 2'b00,
      type_inst = 2'b01,
      type_data = 2'b10
    } bram_type_t;

    typedef struct packed {
      logic valid;
      bram_type_t bmem_trans_type;
      logic [31:0] addr;
    } bqueue_entry_t;

endpackage : bram_types

package rv32i_types;

typedef enum logic [6:0] {
    op_lui       = 7'b0110111, // load upper imemediate (U type)
    op_auipc     = 7'b0010111, // add upper imemediate PC (U type)
    op_jal       = 7'b1101111, // jump and link (J type)
    op_jalr      = 7'b1100111, // jump and link register (I type)
    op_br        = 7'b1100011, // branch (B type)
    op_load      = 7'b0000011, // load (I type)
    op_store     = 7'b0100011, // store (S type)
    op_imm       = 7'b0010011, // arith ops with register/imemediate operands (I type)
    op_reg       = 7'b0110011  // arith ops with register operands (R type)
  } rv32i_opcode;

  typedef enum logic [2:0] {
    alu_add = 3'b000,
    alu_sll = 3'b001,
    alu_sra = 3'b010,
    alu_sub = 3'b011,
    alu_xor = 3'b100,
    alu_srl = 3'b101,
    alu_or  = 3'b110,
    alu_and = 3'b111
  } alu_ops;

  typedef enum logic [2:0] {
    beq  = 3'b000,
    bne  = 3'b001,
    blt  = 3'b100,
    bge  = 3'b101,
    bltu = 3'b110,
    bgeu = 3'b111
  } branch_funct3_t;

  typedef enum logic [2:0] {
    lb  = 3'b000,
    lh  = 3'b001,
    lw  = 3'b010,
    lbu = 3'b100,
    lhu = 3'b101
  } load_funct3_t;

  typedef enum logic [2:0] {
    sb = 3'b000,
    sh = 3'b001,
    sw = 3'b010
  } store_funct3_t;

  typedef enum logic [2:0] {
    add  = 3'b000, //check logic 30 for sub if op_reg opcode (funct7)
    sll  = 3'b001,
    slt  = 3'b010,
    sltu = 3'b011,
    axor = 3'b100,
    sr   = 3'b101, //check logic 30 for logical/arithmetic (funct7)
    aor  = 3'b110,
    aand = 3'b111
  } arith_funct3_t;

  typedef enum logic [2:0] {
    mul      = 3'b000,
    mulh     = 3'b001,
    mulhsu   = 3'b010,
    mulhu    = 3'b011,
    div      = 3'b100,
    divu     = 3'b101,
    rem      = 3'b110,
    remu     = 3'b111
  } muldiv_funct3_t;

  typedef enum logic [6:0] {
    base_f7    = 7'b0000000,
    sub_sra_f7 = 7'b0100000,
    mul_div_f7 = 7'b0000001  // check funct3 for mul/div specifics
  } arith_funct7_t;

  typedef struct packed {
    logic [31:0] instr;
    logic [31:0] pc;
    logic [31:0] pc_next;
    logic [63:0] order;
    logic branch_prediction;
    logic        is_jal_jalr_push;
    logic        is_jalr_predicted;
  } i_queue_t;

  typedef struct packed {
    logic        valid;
    rv32i_opcode opcode;
    logic [31:0] pc;
    logic [31:0] instr;
    logic [31:0] imm;
    logic [2:0]  funct3;
    logic [6:0]  funct7;
    logic [4:0]  rd;
    logic [4:0]  rs1;
    logic [4:0]  rs2;
    //logic [31:0] rs1_v;
    //logic [31:0] rs2_v;

    logic [63:0] order;
    logic [31:0] pc_next;
    logic branch_prediction;
    logic        is_jal_jalr_push;
    logic        is_jalr_predicted;
  } id_rn_t;

  typedef struct packed {
    logic        valid;
    rv32i_opcode opcode;
    logic [31:0] pc;
    logic [31:0] instr;
    logic [31:0] imm;
    logic [2:0]  funct3;
    logic [6:0]  funct7;
    logic [5:0]  pdest;     //rd
    logic [5:0]  paddr1;    //rs1
    logic [5:0]  paddr2;    //rs2
    //logic [31:0] pdata1;   //rs1_v
    //logic [31:0] pdata2;   //rs2_v
    logic [4:0]  rd;
    logic [4:0]  rs1;
    logic [4:0]  rs2;
    logic pdest_ready;
    logic paddr1_ready;
    logic paddr2_ready;
    logic [4:0] rob_index;

    logic [63:0] order;
    logic [31:0] pc_next;
    logic branch_prediction;
    logic        is_jal_jalr_push;
    logic        is_jalr_predicted;
  } rn_is_t;

  typedef enum logic [1:0] {
    sig_sig_lo = 2'b00,
    sig_sig_hi = 2'b01,
    sig_uns_hi = 2'b10,
    uns_uns_hi = 2'b11
   } mul_op;

   typedef enum logic [1:0] {
    sig_div = 2'b00,
    uns_div = 2'b01,
    sig_rem = 2'b10,
    uns_rem = 2'b11
   } div_op;

   typedef enum logic [1:0] {
    slti_oper  = 2'b00,
    sltiu_oper = 2'b01,
    slt_oper   = 2'b10,
    sltu_oper  = 2'b11
   } slt_type_t;

  typedef struct packed {
    //RS_READY CHECKING & INSTRUCTION VALID, DO NOT TOUCH, TIED TO RESERVATRION QUEUE ARCHITECTURE!!!!!!!
    logic        valid;
    logic        rs1_ready;
    logic        rs2_ready;
    logic [5:0]  paddr1;
    logic        paddr2_exists;
    logic [5:0]  paddr2;

    //RVFI
    logic [63:0] order;
    logic [31:0] instr;
    logic [31:0] pc_next;
    logic [4:0]  rs1_addr;
    logic [4:0]  rs2_addr;
    logic [31:0] rs1_rdata;
    logic [31:0] rs2_rdata;
    logic [4:0]  rd_addr;
    logic [31:0] rd_wdata;
    logic [31:0] pc_rdata;
    logic [31:0] pc_wdata;
    logic [31:0] mem_addr;
    logic [3:0]  mem_rmask;
    logic [3:0]  mem_wmask;
    logic [31:0] mem_rdata;
    logic [31:0] mem_wdata;

    //Rest
    logic [2:0]  alu_operation; // alu_ops
    logic [5:0]  pdest;
    logic        is_alu_imm;
    logic [19:0] alu_t_imm;   //Slice [11:0] for imm instructions, 19 for lui, auipc
    logic        is_auipc;
    logic        is_lui;
    logic [31:0] pc;
    logic [4:0] rob_index;
  } alu_transaction_t;

  typedef struct packed {
    //RS_READY CHECKING & INSTRUCTION VALID, DO NOT TOUCH, TIED TO RESERVATRION QUEUE ARCHITECTURE!!!!!!!
    logic        valid;
    logic        rs1_ready;
    logic        rs2_ready;
    logic [5:0]  paddr1;
    logic        paddr2_exists;
    logic [5:0]  paddr2;

    //RVFI
    logic [63:0] order;
    logic [31:0] pc_next;
    logic [31:0] pc;
    logic [31:0] instr;
    logic [4:0]  rs1_addr;
    logic [4:0]  rs2_addr;
    logic [31:0] rs1_rdata;
    logic [31:0] rs2_rdata;
    logic [4:0]  rd_addr;
    logic [31:0] rd_wdata;
    logic [31:0] pc_rdata;
    logic [31:0] pc_wdata;
    logic [31:0] mem_addr;
    logic [3:0]  mem_rmask;
    logic [3:0]  mem_wmask;
    logic [31:0] mem_rdata;
    logic [31:0] mem_wdata;

    //Rest
    logic [1:0]  mul_operation; // mul_op
    logic [5:0]  pdest;
    logic [4:0] rob_index;
  } mul_transaction_t;

  typedef struct packed {
    //RS_READY CHECKING & INSTRUCTION VALID, DO NOT TOUCH, TIED TO RESERVATRION QUEUE ARCHITECTURE!!!!!!!
    logic        valid;
    logic        rs1_ready;
    logic        rs2_ready;
    logic [5:0]  paddr1;
    logic        paddr2_exists;
    logic [5:0]  paddr2;

    //RVFI
    logic [63:0] order;
    logic [31:0] instr;
    logic [31:0] pc_next;
    logic [31:0] pc;
    logic [4:0]  rs1_addr;
    logic [4:0]  rs2_addr;
    logic [31:0] rs1_rdata;
    logic [31:0] rs2_rdata;
    logic [4:0]  rd_addr;
    logic [31:0] rd_wdata;
    logic [31:0] pc_rdata;
    logic [31:0] pc_wdata;
    logic [31:0] mem_addr;
    logic [3:0]  mem_rmask;
    logic [3:0]  mem_wmask;
    logic [31:0] mem_rdata;
    logic [31:0] mem_wdata;

    //Rest
    logic [1:0]  div_operation;  // div_op
    logic [5:0]  pdest;
    logic [4:0] rob_index;
  } div_transaction_t;

  typedef struct packed {
    //RS_READY CHECKING & INSTRUCTION VALID, DO NOT TOUCH, TIED TO RESERVATRION QUEUE ARCHITECTURE!!!!!!!
    logic        valid;
    logic        rs1_ready;
    logic        rs2_ready;
    logic [5:0]  paddr1;
    logic        paddr2_exists;
    logic [5:0]  paddr2;

    logic branch_prediction;
    logic        is_jal_jalr_push;
    logic        is_jalr_predicted;

    //RVFI
    logic [63:0] order;
    logic [31:0] instr;
    logic [31:0] pc;
    logic [31:0] pc_next;
    logic [4:0]  rs1_addr;
    logic [4:0]  rs2_addr;
    logic [31:0] rs1_rdata;
    logic [31:0] rs2_rdata;
    logic [4:0]  rd_addr;
    logic [31:0] rd_wdata;
    logic [31:0] pc_rdata;
    logic [31:0] pc_wdata;
    logic [31:0] mem_addr;
    logic [3:0]  mem_rmask;
    logic [3:0]  mem_wmask;
    logic [31:0] mem_rdata;
    logic [31:0] mem_wdata;

    //Rest
    logic        is_jal;
    logic        is_jalr;
    logic        is_branch; // 1 - branch, 0 - slt[u]
    logic [1:0]  slt_type;  // 0 - slti, 1 - sltiu, 2 - slt, 3 - sltu
    logic [2:0]  cmp_operation;
    logic [5:0]  pdest;
    logic [11:0] br_cmp_imm;
    logic [20:0] jal_imm;
    logic [31:0] br_offset;
    logic [4:0] rob_index;
  } br_cmp_transaction_t;

  typedef struct packed {
    //RS_READY CHECKING & INSTRUCTION VALID, DO NOT TOUCH, TIED TO RESERVATRION QUEUE ARCHITECTURE!!!!!!!
    logic        valid;
    logic        rs1_ready;
    logic        rs2_ready;
    logic [5:0]  mem_base_paddr1;
    logic        paddr2_exists;
    logic [5:0]  mem_src_paddr2;

    logic        is_store;
    logic        sent_store_to_wb;

    //RVFI
    logic [63:0] order;
    logic [31:0] instr;
    logic [31:0] pc;
    logic [31:0] pc_next;
    logic [4:0]  rs1_addr;
    logic [4:0]  rs2_addr;
    logic [31:0] rs1_rdata;
    logic [31:0] rs2_rdata;
    logic [4:0]  rd_addr;
    logic [31:0] rd_wdata;
    logic [31:0] pc_rdata;
    logic [31:0] pc_wdata;
    logic [31:0] mem_addr;
    logic [3:0]  mem_rmask;
    logic [3:0]  mem_wmask;
    logic [31:0] mem_rdata;
    logic [31:0] mem_wdata;

    logic [11:0] mem_imm;
    logic [2:0]  mem_funct3;
    logic [5:0]  pdest;
    logic [4:0]  rob_index;
  } mem_transaction_t;


  typedef struct packed {
    logic valid;
    logic branch_taken;
    logic [31:0] rd_v;    // output of funct unit
    logic [5:0]  pdest;  
    logic [4:0]  rd;
    logic [4:0]  rob_index;

    logic [63:0] order;
    logic [31:0] pc;
    logic [31:0] pc_next;
    logic [4:0] rs1_addr;
    logic [4:0] rs2_addr;
    logic [31:0] rs1_rdata;
    logic [31:0] rs2_rdata;
    logic [31:0] instr;

    logic [31:0] mem_addr;
    logic [3:0]  mem_rmask;
    logic [3:0]  mem_wmask;
    logic [31:0] mem_rdata;
    logic [31:0] mem_wdata;

    logic branch_prediction;
    logic        is_jal_jalr_push;
    logic        is_jalr_predicted;
  } ex_wb_t;

  typedef union packed {
    logic [31:0] word;

    struct packed {
      logic [11:0] i_imm;
      logic [4:0]  rs1;
      logic [2:0]  funct3;
      logic [4:0]  rd;
      rv32i_opcode opcode;
    } i_type;

    struct packed {
      logic [6:0]  funct7;
      logic [4:0]  rs2;
      logic [4:0]  rs1;
      logic [2:0]  funct3;
      logic [4:0]  rd;
      rv32i_opcode opcode;
    } r_type;

    struct packed {
      logic [11:5] imm_s_top;
      logic [4:0]  rs2;
      logic [4:0]  rs1;
      logic [2:0]  funct3;
      logic [4:0]  imm_s_bot;
      rv32i_opcode opcode;
    } s_type;

    struct packed {
      logic [31:12] imm;
      logic [4:0]   rd;
      rv32i_opcode  opcode;
    } j_type;

    struct packed {
      logic         offset_12;
      logic [30:25] offset_10_5;
      logic [24:20] rs2;
      logic [19:15] rs1;
      logic [14:12] funct3;
      logic [11:8]  offset_4_1;
      logic         offset_11;
      rv32i_opcode  opcode;
    } b_type;
  } instr_t;

  typedef struct packed {
    logic commit;     
    logic [4:0] index;
    logic valid;
    rv32i_opcode opcode;
    logic [5:0] pdest;
    logic [4:0] rd;
    logic br_pred;
    logic br_result;

    logic [63:0] order;
    logic [31:0] pc;
    logic [31:0] pc_next;
    logic [31:0] instr;
    logic [4:0] rs1_addr;
    logic [4:0] rs2_addr;
    logic [31:0] rs1_rdata;
    logic [31:0] rs2_rdata;
    logic [31:0] rd_wdata;

    logic [31:0] mem_addr;
    logic [3:0]  mem_rmask;
    logic [3:0]  mem_wmask;
    logic [31:0] mem_rdata;
    logic [31:0] mem_wdata;

    logic branch_prediction;
    logic        is_jal_jalr_push;
    logic        is_jalr_predicted;
  } rob_type;



endpackage : rv32i_types


package centralized_params; // Synth warning when using parameter and not localparam
    import rv32i_types::*;

    //Reservation Stations
    localparam ALU1_RES_Q_DEPTH = 8;
    localparam ALU1_RES_Q_WIDTH = $bits(alu_transaction_t);

    localparam MUL1_RES_Q_DEPTH = 4;
    localparam MUL1_RES_Q_WIDTH = $bits(mul_transaction_t);

    localparam DIV1_RES_Q_DEPTH = 4;
    localparam DIV1_RES_Q_WIDTH = $bits(div_transaction_t);

    localparam BR1_RES_Q_DEPTH  = 4;
    localparam BR1_RES_Q_WIDTH  = $bits(br_cmp_transaction_t);

    localparam MEM1_RES_Q_DEPTH = 4;
    localparam MEM1_RES_Q_WIDTH = $bits(mem_transaction_t);
    //End Reservation Stations

    //FU's
    localparam MUL1_A_WIDTH     = 33;
    localparam MUL1_B_WIDTH     = 33;
    localparam MUL1_WIDTH       = 33;
    localparam MUL1_TC_MODE     = 1; // 0 unsigned, 1 2's complement
    localparam MUL1_NUM_CYC     = 5; // between 3 and a_width
    localparam MUL1_RST_MODE    = 1; // 0 async, 1 sync reset
    localparam MUL1_INP_MODE    = 1; // Registered inputs?
    localparam MUL1_OUT_MODE    = 1; // Registered outputs?
    localparam MUL1_EARLY_START = 0; // 1 - start in 1st cycle, 0 - start in 2nd cycle

    localparam DIV1_A_WIDTH     = 33;
    localparam DIV1_B_WIDTH     = 33;
    localparam DIV1_WIDTH       = 33;
    localparam DIV1_TC_MODE     = 1; // 0 unsigned, 1 2's complement
    localparam DIV1_NUM_CYC     = 32; // between 3 and a_width
    localparam DIV1_RST_MODE    = 1; // 0 async, 1 sync reset
    localparam DIV1_INP_MODE    = 1; // Registered inputs?
    localparam DIV1_OUT_MODE    = 1; // Registered outputs?
    localparam DIV1_EARLY_START = 0; // 1 - start in 1st cycle, 0 - start in 2nd cycle
    //End FU's

    // ROB
    localparam ROB_DEPTH = 32;
    localparam ROB_WIDTH = $bits(rob_type);
    localparam ROB_ADDR_WIDTH = $clog2(ROB_DEPTH);

    // CPU Stats
    localparam NUM_PHYS_REGS = 64;
    localparam PADDR_WIDTH = $clog2(NUM_PHYS_REGS);

endpackage : centralized_params

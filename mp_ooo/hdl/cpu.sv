module cpu
(
    input   logic               clk,
    input   logic               rst,

    output  logic   [31:0]      bmem_addr,
    output  logic               bmem_read,
    output  logic               bmem_write,
    output  logic   [63:0]      bmem_wdata,
    input   logic               bmem_ready,

    input   logic   [31:0]      bmem_raddr,
    input   logic   [63:0]      bmem_rdata,
    input   logic               bmem_rvalid
);

  logic   [31:0]  ufp_addr;
  logic   [3:0]   ufp_rmask;
  logic   [3:0]   ufp_wmask;
  logic   [31:0]  ufp_rdata;
  logic   [31:0]  ufp_wdata;
  logic           ufp_resp;

  logic [31:0] pc;
  logic [31:0] pc_next;

  logic [31:0] instr;
  logic instr_valid;
  logic fetch_stall;
  logic cache_mem_stall;

  logic [31:0] decode_instr;
  logic decode_valid;

  // Will need from cache
  logic [255:0] ufp_line;
  logic dfp_resp;

  // assign ufp_addr = '0;  Setting in fetch?
  //assign ufp_rmask = '0;  Setting in fetch?
  assign ufp_wmask = '0;
  assign ufp_wdata = '0;

  assign dfp_resp = '0;
  //assign fetch_stall = '0;    // if queue is full
  assign decode_valid = '0;
  

  cache_with_serdes cache(.*);

  always_comb begin
    if(rst) begin
      pc_next = pc;
    end
    else begin
      pc_next = pc + 'd4;
    end
  end

  always_ff @(posedge clk) begin
    if (rst) begin
      pc    <= 32'haaaaa000;
    end
    else if(cache_mem_stall) begin
      pc <= pc;
    end
      else begin
        pc <= pc_next;
      end
  end

  fetch fetch(
    //inputs
    .clk(clk),
    .rst(rst),
    .ufp_line(ufp_line),
    //.ufp_rdata(dfp_rdata),
    .ufp_resp(ufp_resp),
    .fetch_stall(fetch_stall),
    .pc(pc),
    .pc_next(pc_next),
    
    // outputs
    .ufp_rmask(ufp_rmask),
    .ufp_addr(ufp_addr),
    .instr(instr),
    .instr_valid(instr_valid),
    .cache_mem_stall(cache_mem_stall)
  );

  buffer_queue instruction_queue(
    .clk(clk),
    .rst(rst),
    .we(instr_valid),
    .wdata(instr),
    .re(decode_valid),
    .rdata(decode_instr),
    .full(fetch_stall)
  );


endmodule : cpu

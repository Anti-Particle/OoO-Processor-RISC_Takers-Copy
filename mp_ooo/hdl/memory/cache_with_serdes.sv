module cache_with_serdes(
  input   logic           clk,
  input   logic           rst,

  // instruction cpu side signals
  input   logic   [31:0]  inst_addr,
  input   logic           inst_read,
  output  logic           inst_resp,
  output  logic   [255:0] inst_line,
  //output  logic   [31:0]  inst_rdata,
  output  logic   [31:0]  inst_addr_latch,
  output  logic           icache_ready,

  input   logic   [31:0]  pc,

  // data cpu side signals
  input   logic   [31:0]  dmem_addr,
  input   logic   [3:0]   dmem_rmask,
  input   logic   [3:0]   dmem_wmask,
  output  logic   [31:0]  dmem_rdata,
  input   logic   [31:0]  dmem_wdata,
  output  logic           dmem_resp,
  output  logic   [255:0] data_line,
  output  logic   [31:0]  dmem_raddr,

  output  logic           dcache_is_holding,
  output  logic           dcache_started_holding,

  // dram side signals
  output  logic   [31:0]  bmem_addr,
  output  logic           bmem_read,
  output  logic           bmem_write,
  output  logic   [63:0]  bmem_wdata,
  input   logic           bmem_ready,

  input   logic   [31:0]  bmem_raddr,
  input   logic   [63:0]  bmem_rdata,
  input   logic           bmem_rvalid,

  input   logic           branch_mispredict
);

  logic   [3:0]       inst_rmask;
  assign  inst_rmask = {4{inst_read}};

  logic   [31:0]      dfp_addr;
  logic               dfp_read;
  logic               dfp_write;
  logic   [255:0]     dfp_rdata;
  logic   [255:0]     dfp_wdata;
  logic               dfp_resp;
  logic               dfp_ready;

  logic   [31:0]      idfp_addr;
  logic               idfp_read;
  logic               idfp_write;
  logic   [255:0]     idfp_rdata;
  logic   [255:0]     idfp_wdata;
  logic               idfp_resp;
  logic               idfp_ready;
  logic               idfp_requesting;

  logic               idfp_ack;
  logic   [31:0]      idfp_raddr;
  logic               icache_error;

  logic   [31:0]      ddfp_addr;
  logic               ddfp_read;
  logic               ddfp_write;
  logic   [255:0]     ddfp_rdata;
  logic   [255:0]     ddfp_wdata;
  logic               ddfp_resp;
  logic               ddfp_ready;
  logic               ddfp_requesting;


  assign idfp_write = '0;
  assign idfp_wdata = '0;

  assign idfp_ack = 1'b1;

  logic [31:0] hold_idfp_addr;

  enum logic {INST, DATA} cache_priority;

  logic icache_busy;
  logic dcache_busy;

  always_comb begin

    dfp_addr   = 'x;
    dfp_read   = '0;
    dfp_write  = '0;
    idfp_rdata = 'x; 
    ddfp_rdata = 'x; 
    dfp_wdata  = 'x;
    idfp_resp  = '0;
    ddfp_resp  = '0;
    idfp_ready = '0; 
    ddfp_ready = '0; 
    if(icache_busy) begin
      dfp_addr   = idfp_addr;
      dfp_read   = idfp_read;
      dfp_write  = idfp_write;
      idfp_rdata = dfp_rdata; 
      ddfp_rdata = 'x; 
      dfp_wdata  = idfp_wdata;
      idfp_resp  = dfp_resp;
      ddfp_resp  = '0;
      idfp_ready = dfp_ready; 
      ddfp_ready = '0;
    end
    else if(dcache_busy) begin
      dfp_addr   = ddfp_addr;
      dfp_read   = ddfp_read;
      dfp_write  = ddfp_write;
      ddfp_rdata = dfp_rdata; 
      idfp_rdata = 'x; 
      dfp_wdata  = ddfp_wdata;
      ddfp_resp  = dfp_resp;
      idfp_resp  = '0;
      ddfp_ready = dfp_ready; 
      idfp_ready = '0; 
    end
    else if(idfp_requesting && !ddfp_requesting) begin
      dfp_addr   = idfp_addr;
      dfp_read   = idfp_read;
      dfp_write  = idfp_write;
      idfp_rdata = dfp_rdata; 
      ddfp_rdata = 'x; 
      dfp_wdata  = idfp_wdata;
      idfp_resp  = dfp_resp;
      ddfp_resp  = '0;
      idfp_ready = dfp_ready; 
      ddfp_ready = '0;
    end
    else if(ddfp_requesting && !idfp_requesting) begin
      dfp_addr   = ddfp_addr;
      dfp_read   = ddfp_read;
      dfp_write  = ddfp_write;
      ddfp_rdata = dfp_rdata; 
      idfp_rdata = 'x; 
      dfp_wdata  = ddfp_wdata;
      ddfp_resp  = dfp_resp;
      idfp_resp  = '0;
      ddfp_ready = dfp_ready; 
      idfp_ready = '0; 
    end
    else if(idfp_requesting && ddfp_requesting) begin
      if(cache_priority == INST) begin
        dfp_addr   = idfp_addr;
        dfp_read   = idfp_read;
        dfp_write  = idfp_write;
        idfp_rdata = dfp_rdata; 
        ddfp_rdata = 'x; 
        dfp_wdata  = idfp_wdata;
        idfp_resp  = dfp_resp;
        ddfp_resp  = '0;
        idfp_ready = dfp_ready; 
        ddfp_ready = '0; 
      end
      else begin
        dfp_addr   = ddfp_addr;
        dfp_read   = ddfp_read;
        dfp_write  = ddfp_write;
        ddfp_rdata = dfp_rdata; 
        idfp_rdata = 'x; 
        dfp_wdata  = ddfp_wdata;
        ddfp_resp  = dfp_resp;
        idfp_resp  = '0;
        ddfp_ready = dfp_ready; 
        idfp_ready = '0; 
      end
    end
  end

  always_ff @(posedge clk) begin
    if(rst) begin
      icache_busy <= 1'b0;
      dcache_busy <= 1'b0;
    end
    else if(dcache_busy && dfp_resp)
      dcache_busy <= 1'b0;
    else if(icache_busy && dfp_resp)
      icache_busy <= 1'b0;
    else if(idfp_requesting && !ddfp_requesting && !dcache_busy)
      icache_busy <= 1'b1;
    else if(ddfp_requesting && !idfp_requesting && !icache_busy)
      dcache_busy <= 1'b1;
    else if(idfp_requesting && ddfp_requesting) begin
      if(cache_priority == INST && !dcache_busy) begin
        icache_busy <= 1'b1;
      end
      else if(cache_priority == DATA && !icache_busy)
        dcache_busy <= 1'b1;
    end
  end

  always_ff @(posedge clk) begin
    if(rst)
      hold_idfp_addr <= '0;
    else if(icache_busy && dfp_resp)
      hold_idfp_addr <= '0;
    else if(idfp_requesting && !ddfp_requesting && !dcache_busy)
      hold_idfp_addr <= idfp_addr;
    else if(idfp_requesting && ddfp_requesting) begin
      if(cache_priority == INST && !dcache_busy)
        hold_idfp_addr <= idfp_addr;
    end
  end

  always_ff @(posedge clk) begin
    if(rst || branch_mispredict)
      cache_priority <= INST;
    else if(dfp_resp)
      if(cache_priority == INST)
        cache_priority <= DATA;
      else
        cache_priority <= INST;
  end


  icache_pipe_small inst_cache (
    .clk       (clk),
    .rst       (rst),

    .ufp_addr  (inst_addr),
    .ufp_read  (inst_read),
    .ufp_line  (inst_line),
    //.ufp_rdata (inst_rdata),
    .ufp_resp  (inst_resp),
    .ufp_raddr (inst_addr_latch),
    .ufp_ready (icache_ready),

    .pc_monitor(pc),
    .branch_mispredict(branch_mispredict),

    .dfp_addr  (idfp_addr),
    .dfp_read  (idfp_read),
    .dfp_rdata (idfp_rdata),
    .dfp_resp  (idfp_resp),
    //.dfp_raddr (hold_idfp_addr),
    .dfp_ready (idfp_ready),
    .dfp_ack   (idfp_ack),
    
    .dfp_requesting (idfp_requesting),

    .error (icache_error)
  );

  fsm_cache   data_cache (
    .clk(clk),
    .rst(rst),

    .ufp_addr(dmem_addr),
    .ufp_rmask(dmem_rmask),
    .ufp_wmask(dmem_wmask),
    .ufp_rdata(dmem_rdata),
    .ufp_wdata(dmem_wdata),
    .ufp_resp(dmem_resp),
    .ufp_line(data_line),
    .ufp_addr_latch(dmem_raddr),

    .dfp_addr(ddfp_addr),
    .dfp_read(ddfp_read),
    .dfp_write(ddfp_write),
    .dfp_rdata(ddfp_rdata),
    .dfp_wdata(ddfp_wdata),
    .dfp_resp(ddfp_resp),
    .dfp_ready(ddfp_ready),
    .dfp_requesting(ddfp_requesting),
    .is_holding(dcache_is_holding),
    .started_holding(dcache_started_holding)
  );
  dram_serdes serdes(
    .*
  );
endmodule

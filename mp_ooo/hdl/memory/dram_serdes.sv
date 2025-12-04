module dram_serdes
import bram_types::*;
(
  input   logic               clk,
  input   logic               rst,

  //Cache interface
  input   logic   [31:0]      dfp_addr,
  input   logic               dfp_read,
  input   logic               dfp_write,
  output  logic   [255:0]     dfp_rdata,
  input   logic   [255:0]     dfp_wdata,
  output  logic               dfp_resp,
  output  logic               dfp_ready,

  //Dram interface
  output  logic   [31:0]      bmem_addr,
  output  logic               bmem_read,
  output  logic               bmem_write,
  output  logic   [63:0]      bmem_wdata,
  input   logic               bmem_ready,

  input   logic   [31:0]      bmem_raddr,
  input   logic   [63:0]      bmem_rdata,
  input   logic               bmem_rvalid
);

  logic [63:0]   serialized_wdata [4];
  logic [255:0]  deserialized_rdata;

  logic [31:0]   dfp_addr_latch;
  logic [255:0]  dfp_wdata_latch;

  assign serialized_wdata[0] = dfp_wdata_latch[63:0];
  assign serialized_wdata[1] = dfp_wdata_latch[127:64];
  assign serialized_wdata[2] = dfp_wdata_latch[191:128];
  assign serialized_wdata[3] = dfp_wdata_latch[255:192];

  //=====================================
  //          FOR VERILATOR
  //=====================================

  logic [31:0] bmem_addr_comb;
  logic        bmem_read_comb;
  logic        bmem_write_comb;
  logic [63:0] bmem_wdata_comb;

  always_ff @(posedge clk) begin
    bmem_addr  <= bmem_addr_comb;
    bmem_read  <= bmem_read_comb;
    bmem_write <= bmem_write_comb; 
    bmem_wdata <= bmem_wdata_comb;
  end

  //=====================================

  bram_serdes_state serdes_current, serdes_next;

  always_ff @(posedge clk) begin
    if(rst)
      serdes_current <= idle;
    else
      serdes_current <= serdes_next;
  end 

  always_ff @(posedge clk) begin
    if(serdes_current == idle && (dfp_read || dfp_write))
      dfp_addr_latch <= dfp_addr;
    if(serdes_current == idle && dfp_write)
      dfp_wdata_latch <= dfp_wdata;
  end

  always_ff @(posedge clk) begin
    if(serdes_current == idle)
      deserialized_rdata <= '0;
    else if((serdes_current == read1) && bmem_rvalid && (dfp_addr_latch == bmem_raddr))
      deserialized_rdata[63:0] <= bmem_rdata;
    else if((serdes_current == read2) && bmem_rvalid && (dfp_addr_latch == bmem_raddr))
      deserialized_rdata[127:64] <= bmem_rdata;
    else if((serdes_current == read3) && bmem_rvalid && (dfp_addr_latch == bmem_raddr))
      deserialized_rdata[191:128] <= bmem_rdata;
  end
  
  always_comb begin

    serdes_next = serdes_current;
    dfp_ready = 1'b0;

    dfp_resp = 1'b0;
    dfp_rdata = '0;

    //=====VERILATOR

    bmem_addr_comb = '0;
    bmem_read_comb = 1'b0;
    bmem_write_comb = 1'b0;
    bmem_wdata_comb = '0;

    //==============
    
    // bmem_addr = '0;
    // bmem_read = 1'b0;
    // bmem_write = 1'b0;
    // bmem_wdata = '0;

    unique case(serdes_current)
      idle: begin
        serdes_next = idle;
        dfp_ready = 1'b1;

        if(dfp_read)
          serdes_next = read0;
        else if(dfp_write)
          serdes_next = write0;
      end
      read0: begin
        if(!bmem_ready)
          serdes_next = read0;
        else begin
          serdes_next = read1;

          //=======VERILATOR
          bmem_addr_comb = dfp_addr;
          bmem_read_comb = 1'b1;
          //================
          // bmem_addr = dfp_addr;
          // bmem_read = 1'b1;
        end
      end
      read1: begin
        dfp_ready = 1'b0;

        if(bmem_rvalid && (dfp_addr_latch == bmem_raddr))
          serdes_next = read2;
        else
          serdes_next = read1;
      end
      read2: begin
        dfp_ready = 1'b0;
        serdes_next = read3;
      end
      read3: begin
        dfp_ready = 1'b0;
        serdes_next = read4;
      end
      read4: begin
        serdes_next = idle;
        dfp_ready = 1'b1;
        dfp_resp = 1'b1;
        dfp_rdata[255:192] = bmem_rdata;
        dfp_rdata[191:0] = deserialized_rdata[191:0];
      end
      write0: begin
        if(!bmem_ready)
          serdes_next = write0;
        else begin
          serdes_next = write1;
          //========VERILATOR
          bmem_addr_comb = dfp_addr;
          bmem_write_comb = 1'b1;
          bmem_wdata_comb = serialized_wdata[0];
          //=================
          // bmem_addr = dfp_addr;
          // bmem_write = 1'b1;
          // bmem_wdata = serialized_wdata[0];

          dfp_ready = 1'b0;
        end
      end
      write1: begin
        serdes_next = write2;
        //=========VERILATOR
        bmem_addr_comb = dfp_addr_latch;
        bmem_write_comb = 1'b1;
        bmem_wdata_comb = serialized_wdata[1];
        //==================
        // bmem_addr = dfp_addr_latch;
        // bmem_write = 1'b1;
        // bmem_wdata = serialized_wdata[1];

        dfp_ready = 1'b0;
      end
      write2: begin
        serdes_next = write3;
        //========VERILATOR
        bmem_addr_comb = dfp_addr_latch;
        bmem_write_comb = 1'b1;
        bmem_wdata_comb = serialized_wdata[2];
        //=================
        // bmem_addr = dfp_addr_latch;
        // bmem_write = 1'b1;
        // bmem_wdata = serialized_wdata[2];

        dfp_ready = 1'b0;
      end
      write3: begin
        serdes_next = idle;
        //=======VERILATOR
        bmem_addr_comb = dfp_addr_latch;
        bmem_write_comb = 1'b1;
        bmem_wdata_comb = serialized_wdata[3];
        //================
        // bmem_addr = dfp_addr_latch;
        // bmem_write = 1'b1;
        // bmem_wdata = serialized_wdata[3];

        dfp_resp = 1'b1;
      end
      default: begin
        serdes_next = serdes_current;
      end
    endcase

  end


endmodule : dram_serdes

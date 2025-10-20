package cache_types;

  typedef enum logic [2:0] {
    idle      = 3'b000,
    hit       = 3'b001,
    prewrite  = 3'b010,
    writeback = 3'b011,
    prealloc  = 3'b100,
    allocate  = 3'b101
  } cache_state;

endpackage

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
endpackage
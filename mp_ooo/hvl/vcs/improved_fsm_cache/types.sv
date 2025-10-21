package testbench_types;

    typedef struct packed {
        logic [31:0] address;
        bit transaction_type; 
        bit [3:0]  rmask;
        bit [3:0]  wmask;
        bit [31:0] wdata;

    } input_transaction_t;

    typedef struct packed{
        bit caused_writeback;
        bit caused_allocate;
        bit [31:0]  returned_data;
        bit [255:0] internal_data_array;
        bit [255:0] dfp_writeback_data;
        logic [31:0]  wrote_data;
        bit [31:0] dfp_raddr;
        bit [31:0] dfp_waddr;
        bit [255:0] dfp_rdata;
    } output_transaction_t;

endpackage
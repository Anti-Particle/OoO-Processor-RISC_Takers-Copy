Sam - worked on decode, ex_wb_bus -> made design decision for order of selection functional units that are ready (based on ...), writeback, top-level implementation (cpu.sv), indexing buffer + test cases 
For now using single CDB out of execute, all functional units go to one CDB (for easy one port into ROB), may change based on performance/results

Sam - worked on decode, ex_wb_bus -> made design decision for order of selection functional units that are ready (based on ...), writeback, top-level implementation (cpu.sv), indexing buffer + test cases 
For now using single CDB out of execute, all functional units go to one CDB (for easy one port into ROB), may change based on performance/results

Created ROB -> changed implementation of indexing_buffer (assign queue val in always_comb, update on next clock cycle). Unit tested bus (trying different funct unit regs). Unit tested writeback (essentially writethrough)
Unit tested ROB (Set funct unit regs and saw values propogate through and update ROB as they should)

Can edit index buffer through index and write at same time, instead of one or other

Next, set local params for defined quantities

Rishav - worked on rename, RAT, and PRF -> Wrote rename stage logic (mostly direct assignment from free list, decode stage, and RAT), Free List -> RAT forwarding, regfile with forwarding, and RAT accessing / ready signal assignment. Started work on load-store queue and memory arbiter fsm.

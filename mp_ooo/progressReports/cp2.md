Sam - worked on decode, ex_wb_bus -> made design decision for order of selection functional units that are ready (based on ...), writeback, top-level implementation (cpu.sv), indexing buffer + test cases 
For now using single CDB out of execute, all functional units go to one CDB (for easy one port into ROB), may change based on performance/results

Created ROB -> changed implementation of indexing_buffer (assign queue val in always_comb, update on next clock cycle). Unit tested bus (trying different funct unit regs). Unit tested writeback (essentially writethrough)
Unit tested ROB (Set funct unit regs and saw values propogate through and update ROB as they should)

Can edit index buffer through index and write at same time, instead of one or other

Next, set local params for defined quantities

Rishav - worked on rename, RAT, and PRF -> Wrote rename stage logic (mostly direct assignment from free list, decode stage, and RAT), Free List -> RAT forwarding, regfile with forwarding, and RAT accessing / ready signal assignment. Started work on load-store queue and memory arbiter fsm.

Alex - worked on issue and execute stage. Issue stage combines a big dispatching MUX that takes a single instruction from rename one at a time, and pushes it to appropriate Reservation Station. If required station is full, stalls the pipeline. This is still In-Order. The Execute Stage is the OoO stage. Whenever possible, it can read from all reservation stations at the same time in parallel and route the data to all functional units at the same time

There are 4 independent Functional Units inside execute stage. One for integer ALU operations, one for MUL, one for DIV and one combined for BR and CMP. ALU FU combines the 2 independent adders for AUIPC and LUI, and MP-Pipeline style ALU for everything else. MUL and DIV are both sequential units with 5 cycles to finish the operation. BR/CMP is used for all SLT[i][u] instructions. All the outputs are connected to EX_WB_BUS arbiter that has a priority input: MUL,BR/CMP,DIV,ALU. Whenever 2 outputs are ready at the same time, the execution stage will take stall signals from the ex_wb_bus and hold the values for non-priority outputs until stall is over.
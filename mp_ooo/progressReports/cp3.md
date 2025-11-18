# **Sam**:

My main task for CP3 was to implement branch mispredicts. This required tracing the entire path of a branch instruction, and ensuring that all data structures
in OOO were properly reset when a branch is mispredicted. To manage this signal, the commit stage looks at the head of the ROB. When it is ready to commit,
if there is a branch mispredict taken, we must flush the reservation stations, the stage registers, and the instruction queue. We must also set the
RAT to the RRAT, and reset the free list (set the pointers to indicate full). After combining branch mispredicting with memory, I found a large bug in the 
timing of branching. The free list was seeing duplicate entries, because there were timing issues with writing/reading to the free list at the same time as
reseting it due to a branch. To ammend this issue, I flopped the branch taken signal, which allowed the branching instruction to finish committing before clearing any structures. This required an extra stall of the ROB, but otherwise provided a much smoother opportunity for success. I also helped debug the entirety of the program, which primarily consisted of observing the interaction between the different caches and the execute stage. There were also some adjustments that were needed to be made to the ROB and reservation stations to properly preserve timing during branch mispredicts. Looking towards advanced features, there are many adjustments that can be made to branch instructions to greatly increase the IPC of the processor.

# **Alex**:

My task for CP3 was adding the store and load capabilities to the cpu. We split work with Rishav roughly 50/50, mainly fixing bugs together, since there wasn't too much new RTL, but the bugs were very hard to catch. We ended up with a combined LSQ for loads and stores, the loads partially work out of order with other FU's while stores stall the entire pipeline. With regards to each other in the load/store LSQ, they are strictly in order. We had to add additional functionality to the fsm_cache such as exposing the latches address to compare it to what we are sending and checking on dmem resp, similar functionality as BMEM does, with its bmem_raddr which has to match bmem_addr on bmem_valid. I ended up slightly rewriting priority of INST/DATA in the memory arbiter to not infinitely stall. It might not be the best performance yet, but it is robust nonetheless. We also exposed a pulse signal from the fsm_cache to check whether the branch and flushing happened in the middle of cache transaction so that execute can properly discard its result. 

# **Rishav**:

My main task for CP3 was designing the LSQ and helping Alex with debugging. The designed LSQ is combined and funtionally a modified queue. I also did some research into advanced features and split up the work for advanced features into independent parts each person can work on. I also did some experimenting with synthesis to lower the delay of the circuit and managed to get the delay down to 1.4 ns. I also designed the inital memory arbiter before it had to be replaced.

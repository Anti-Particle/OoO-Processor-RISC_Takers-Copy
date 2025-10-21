# CP1 Progress Report

    Our group spent CP1 working towards setting the foundation for the rest of OOO, applying our joint 
knowledge to complete the mp. The first design decision we made was to select ERR over Tomasulo. We
felt that we had a stronger overall understanding of ERR and that it would give us the best chance to
perform well in the competition, which is one of our group's goals for the project. After deciding on
an ERR implementation, we began discussions on the block diagram, making sure that we all understood
the overarching architecture that are going to spend the rest of the semester working towards. 
Once we ensured that we all had a high level overview of the entire project, we determined who would
work on which aspect of CP1 specifically. 

    We wanted to leverage each group member's strengths in working on individual aspects. Alex 
performed well on mp_cache and had a strong understanding of its features, so he worked towards the 
cacheline to deserialize a DRAM burst. He created an FSM for the cache, which ensured that he had full control of the adapter and memory as a whole for the cache. 
Rishav had experience working with FIFO data structures in System Verilog, so he built the 
parameterizable queue to use in many different structures within the OOO processor. The queue
supports the ability to enqueue and dequeue, and has full/empty flags to ensure that the queue's
state is always known. Sam had a strong understanding of the pipelined process, so he worked on the 
fetch stage. The fetch stage tied together the cache and queue, as it sends an address to the cache,
which is eventually stored in a linebuffer within the fetch stage. From there, the data from the
linebuffer can be sent to the instruction queue in one cycle, with a control to prevent queue overflow.
Rishav created the overall structure and data-flow of the block diagram, with Sam adding some 
additional details for specific hardware structures. 

    Each team member rigorously tested their unit, verifying their results with the rest of the team. The testbenches for the cache and queue
are in the mp_ooo folder, and the fetch stage can be shown by viewing the waveform for any
of the given testcode files. Moving forward, we will work together to build out the remaining
stages and hardware structures necessary to implement all immediate and register instructions
for CP2. 
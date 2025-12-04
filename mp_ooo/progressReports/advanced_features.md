Sam - Did superscalar

Superscalar metrics - IPC
Maybe add counter to track how many times alu_ex_wb writes back an instruction (these are all extra instructions committed only because of two wbs)
Add counter to track how many times two instructions are committed in the same cycle
Counter to track how many times two instructions are in each stage of the pipeline
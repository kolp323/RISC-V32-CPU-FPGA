`timescale 10ns / 1ns

// 提交retire_inst

module WBU (
        input           inst_valid, 

        input   [31:0]  pc,
        input   [31:0]  rf_wdata,
        input           rf_wen,
        input   [ 4:0]  rf_waddr,

        output  [69:0]  inst_retire

);

        assign inst_retire = {pc, rf_wdata, (inst_valid && rf_wen), rf_waddr};

endmodule
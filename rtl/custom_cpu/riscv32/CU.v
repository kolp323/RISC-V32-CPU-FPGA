`timescale 10ns / 1ns

module CU (
        input           IF_ready, // 取指完成
        input           MEM_ready,// 访存完成

        output          Ready_go
);
// 在所有工作完成时，进行一次流水

assign Ready_go = IF_ready && MEM_ready;

endmodule
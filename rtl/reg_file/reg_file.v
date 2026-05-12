`timescale 10 ns / 1 ns

`define DATA_WIDTH 32
`define ADDR_WIDTH 5

module reg_file(
	input                       clk,
	input  [`ADDR_WIDTH - 1:0]  waddr,
	input  [`ADDR_WIDTH - 1:0]  raddr1,
	input  [`ADDR_WIDTH - 1:0]  raddr2,
	input                       wen,
	input  [`DATA_WIDTH - 1:0]  wdata,
	output [`DATA_WIDTH - 1:0]  rdata1,
	output [`DATA_WIDTH - 1:0]  rdata2
);
	
	reg  [`DATA_WIDTH - 1:0] rf [0:`DATA_WIDTH - 1];

	// 同步写入
	always @(posedge clk) begin
		if (wen && waddr != 0)
			rf[waddr] <= wdata; // 非阻塞赋值
	end

	// 异步读取，用assign组合逻辑赋值
	assign rdata1 = {`DATA_WIDTH{raddr1 != 0}} & rf[raddr1];
	assign rdata2 = {`DATA_WIDTH{raddr2 != 0}} & rf[raddr2];

endmodule

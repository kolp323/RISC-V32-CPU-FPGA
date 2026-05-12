`timescale 10ns / 1ns

// #由bypass挑选数据后再传给IDU

module Data_hazard_detector(
	input 	[31:0] 	rf_data1,
	input 	[31:0] 	rf_data2,
	input 	[31:0] 	ex_result, // ID需要即时使用EX的计算结果，为保证时效性，需要连接wire而欸寄存器
	input 	[31:0] 	mem_result, // 上次alu计算存入结果，即ex_mem_result
	input 	[31:0] 	wb_wdata,

	input 	[ 4:0] 	id_rs1,
	input 	[ 4:0] 	id_rs2,
	input 	[ 4:0] 	ex_rd,
	input 	[ 4:0] 	mem_rd,
	input 	[ 4:0] 	wb_rd, // 还未来得及写入（写入在使能拉高的下一个周期）


	output 	[31:0] 	valid_data1,
	output 	[31:0] 	valid_data2,

	input         	EX_MemRead,
    	input         	MEM_MemRead,
	output		Data_hazard
);

// bypass前递
// # EX冒险优先级大于MEM冒险 大于WB冒险
	// 数据冒险信号
	wire  ex_A,  ex_B;
	wire mem_A, mem_B;
	wire  wb_A,  wb_B;

	assign ex_A  = (ex_rd  != 5'b0) && (ex_rd  == id_rs1);
	assign ex_B  = (ex_rd  != 5'b0) && (ex_rd  == id_rs2);
	assign mem_A = (mem_rd != 5'b0) && (mem_rd == id_rs1);
	assign mem_B = (mem_rd != 5'b0) && (mem_rd == id_rs2);
	assign wb_A  = (wb_rd  != 5'b0) && (wb_rd  == id_rs1);
	assign wb_B  = (wb_rd  != 5'b0) && (wb_rd  == id_rs2);

	assign valid_data1 = 	ex_A  ? ex_result  :
				mem_A ? mem_result :
				wb_A  ? wb_wdata   :
				rf_data1;

	assign valid_data2 = 	ex_B  ? ex_result  :
				mem_B ? mem_result :
				wb_B  ? wb_wdata   :
				rf_data2;


	assign Data_hazard = 	( ex_A ||  ex_B) && EX_MemRead || 
				(mem_A || mem_B) && MEM_MemRead;
endmodule

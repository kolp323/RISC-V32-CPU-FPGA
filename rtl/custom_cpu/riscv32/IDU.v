`timescale 10ns / 1ns

/* This module is for ID */

module IDU (
        input           clk,
        input           rst,

// 获取IF_ID缓存数据
        input   [31:0]  inst,
        input   [31:0]  cur_pc, 

// 发送给ID_EX的数据
        // alu/shifter
        output  [31:0]  src_A, src_B,  
        output  [ 3:0]  op,             

        // 访存信号及数据
        output          MemRead,
        output          MemWrite,
        output  [ 3:0]   b_h_w_u,
        output  [31:0]  Write_data,

        // 写回信号及数据
        output           RF_wen,
        output  [ 4:0]   RF_waddr,

// 读寄存器交互
        input   [31:0]  rdata1, // # 由bypass挑选数据后再传给IDU 
        input   [31:0]  rdata2,
        output  [ 4:0]  raddr1,
        output  [ 4:0]  raddr2,

// 反馈给IF的pc
        output  [31:0]  new_pc // 下条指令的取指地址

// 控制信号
        // output           ID_read_rs1, // ? 不如直接约束raddr1 2
        // output           ID_read_rs2  // TODO: delete

);

        // ALUop 
	localparam  SUB = 3'b000; //SUB 000 
	localparam  ADD = 3'b001; //ADD 001
	localparam  SLT = 3'b010; //SLT 010
	localparam SLTU = 3'b011; //SLTU 011
	localparam  XOR = 3'b100; //XOR 100
	localparam   OR = 3'b110; //OR 110
	localparam  AND = 3'b111; //AND 111 

        // instruction decode
	wire [ 6:0]     opcode;
	wire [ 4:0]     shamt; 
        wire [ 4:0]     rs1, rs2, rd;
	wire [ 2:0]     funct3;
	wire [ 6:0]     funct7;
	wire [31:0]     I_imm, S_imm, B_imm, U_imm, J_imm;

        // control signal
        wire U_type, J_type, I_type, B_type, S_type, R_type;
	wire I_load, I_calcu;
	wire R_shift; // SLL, SRL, SRA
	wire I_shift; // SLLI, SRLI, SRAI
	wire jump, jal, jalr;
	wire lui;
	wire b, h, w, u;
        
	/*======================================================================================================*/
	/*		                           instruction decode						 */
	/*======================================================================================================*/
        /* break down the instruction */
	assign opcode	 	= inst[ 6: 0];
	assign rd    		= inst[11: 7];
	assign funct3     	= inst[14:12];
	assign rs1     		= inst[19:15];
	assign rs2  		= inst[24:20];
	assign shamt  		= inst[24:20];
	assign funct7  		= inst[31:25];
	assign I_imm    	= {{21{inst[31]}}, inst[30: 20]};
	assign S_imm    	= {{21{inst[31]}}, inst[30:25], inst[11: 7]};
	assign B_imm    	= {{20{inst[31]}}, inst[7],  inst[30:25], inst[11: 8], 1'b0};
	assign U_imm    	= {{ inst[31:12]}, 12'b0};
	assign J_imm    	= {{12{inst[31]}}, inst[19:12], inst[20], inst[30:21], 1'b0};

	/* generate control signals */
	assign jump   	=  opcode[2] &&  opcode[6];
	assign jalr   	=  jump	     && !opcode[3]; // JALR
	assign jal    	=  jump	     &&  opcode[3]; // JAL
	assign I_load 	= !opcode[2] && (opcode[5:4] == 2'b00);
	assign I_calcu 	= !opcode[2] && (opcode[5:4] == 2'b01); // Actually, SLLI,SRLI,SRAI are in R_type, but we treat them as I_type(use rs2 as imm)

	assign I_type  	=  jalr || I_load || I_calcu;
	assign U_type 	=  opcode[2] && !opcode[6]; // LUI, AUIPC
	assign J_type 	=  jump	     &&  opcode[3]; // JAL
	assign B_type 	= !opcode[2] && (opcode[6:5] == 2'b11); // BEQ, BNE, BLT, BGE, BLTU, BGEU
	assign S_type 	= !opcode[2] && (opcode[6:4] == 3'b010); // SB, SH, SW
	assign R_type 	= !opcode[2] && (opcode[6:4] == 3'b011); 

	assign R_shift 	=  R_type    && (funct3[1:0] == 2'b01); // SLL,SRL,SRA
	assign I_shift 	=  I_calcu   && (funct3[1:0] == 2'b01); // SLLI,SRLI,SRAI
	assign lui	=  U_type    &&  opcode[5]; 

        /* mem */
        assign b = (funct3[1:0] == 2'b00);
	assign h = (funct3[1:0] == 2'b01);
	assign w = (funct3[1:0] == 2'b10);
	assign u =  funct3[2]; // u=1: zero_extend

        /*======================================================================================================*/
	/*		                           Register File						  */						
	/*======================================================================================================*/
        // reg [31:0] data1, data2;
 // ! 可能出错 ！！！！！！！！！！！！！！！！！！！！！！！！！！！！！！！！！
        assign raddr1 = rs1 & {5{I_type || B_type || S_type || R_type}};
        assign raddr2 = rs2 & {5{B_type || S_type || R_type}}; 

        assign RF_wen = I_load || U_type || I_calcu || R_type || jump;
        assign RF_waddr = rd;

        /*======================================================================================================*/
	/*		                           SRC and OP select						 */
	/*======================================================================================================*/
        wire alu_shifter;
        assign  src_A =         {32{!(U_type || jump)}}        & rdata1| // 非jump和U_type指令操作数一律为[rs1]
                                {32{  U_type && !lui || jump}} & cur_pc; // 计算写回数据 AUIPC:U_imm+pc  LUI:U_imm + 0 jump:pc+4    
        assign  src_B =         {32{U_type}} & U_imm|
                                {32{jump  }} & 32'h4|
                                {32{I_type}} & I_imm| // Shifter只取5位shamt
                                {32{S_type}} & S_imm|
                                {32{R_type || B_type}} & rdata2;

        assign alu_shifter = !(I_shift || R_shift); // 1为alu，0为shifter
        assign op    =  {alu_shifter, // 第一位为器件选择信号
                        {3{(I_load || S_type || U_type || jump)}} & ADD|
                        {3{B_type }} & {1'b0, funct3[2:1]}|
                        {3{I_calcu && !I_shift}} & ( (|funct3) ? funct3 : ADD)| // 包括运算类和jalr
                        {3{R_type  && !R_shift}} & (!(|funct3) && !funct7[5] ? ADD : funct3)|
                        {3{I_shift || R_shift }} & {1'b0, funct3[2], funct7[5]}}; // Shiftop只取2位
                        
        /*======================================================================================================*/
	/*		                           MEM						                */						
	/*======================================================================================================*/
        assign b_h_w_u = {b,h,w,u};
        assign MemRead  = I_load;
        assign MemWrite = S_type;

	assign Write_data =	{32{S_type &&  b}} & {4{rdata2[ 7:0]} }|
				{32{S_type &&  h}} & {2{rdata2[15:0]} }|
				{32{S_type &&  w}} &    rdata2[31:0]   ;

        /*======================================================================================================*/
	/*		                           pc计算						         */						
	/*======================================================================================================*/
        wire    [31:0]  pc_next;
        wire    [31:0]  pc_jump, pc_jalr, pc_Jal;
        wire    [31:0]  pc_branch;

        assign pc_next  = cur_pc + 32'h4;
        assign pc_jalr   = rdata1 + I_imm; // jalr，最低位需设为0
        assign pc_Jal   = cur_pc + J_imm; // jal
        assign pc_jump  = jal ? pc_Jal : {pc_jalr[31:1], 1'b0};
        assign pc_branch = cur_pc + B_imm;

        // 分支跳转判断
        wire Zero, slt_res, sltu_res;
        wire branch_sign;
        assign Zero     = (rdata1 == rdata2);   // ! 注意这里使用了rdata1！！！！！！！！！！！！
        assign slt_res  = ($signed(rdata1) < $signed(rdata2));
        assign sltu_res = (rdata1 < rdata2);

        assign branch_sign =	B_type && (
                                !funct3[2] && (funct3[0] ^ Zero) || // BEQ, BNE
                                 funct3[2] && !funct3[1] && (funct3[0] ^ slt_res )|| // BLT, BGE
                                 funct3[2] &&  funct3[1] && (funct3[0] ^ sltu_res)   // BLTU, BGEU
                                 ); 

        assign new_pc =         {32{jump}}                   & pc_jump  |
                                {32{branch_sign}}            & pc_branch|
                                {32{!(jump || branch_sign)}} & pc_next  ;


endmodule
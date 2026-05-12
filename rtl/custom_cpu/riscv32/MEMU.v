`timescale 10ns / 1ns
module MEMU (
        input rst,
        input clk,

        input   [31:0]  result, // 可以是写入rf的数据、也可以是访存地址
        input   [ 3:0]  b_h_w_u,
        input           MemRead_in,
        input           MemWrite_in,

        // 读内存
        output          MemRead,
        input   [31:0]  Read_data, 
        // 写内存
        output          MemWrite,
        output  [ 3:0]  MemWriteStrb,
        // 握手信号
        input           Mem_Req_Ready,
        output          Read_data_Ready,
        input           Read_data_Valid,

        // 写寄存器
        output  [31:0]  rf_wdata,

        // 控制信号
        output          MEM_ready,
        output          Ready_go
);

        // state
        localparam WT         = 5'b00001; 
        localparam LD         = 5'b00010; 
        localparam RDW        = 5'b00100;
        localparam ST         = 5'b01000; 
        localparam RDY        = 5'b10000;

        // FSM
        reg  [4:0] current_state;
        wire [4:0] next_state;
        wire state_WT, state_ST, state_LD, state_RDW, state_RDY;

	/*======================================================================================================*/
	/*		                                FSM						        */
	/*======================================================================================================*/
        assign state_WT         = current_state[0]; // 等待有效的使能信号
        assign state_LD         = current_state[1];
        assign state_RDW        = current_state[2];
        assign state_ST         = current_state[3];
        assign state_RDY        = current_state[4];

        /* First stage */
        always @(posedge clk) begin
		if (rst) 	begin current_state <= WT; 		end
		else 		begin current_state <= next_state; 	end
	end

        /* Second stage */
        assign next_state =     {5{state_WT }} & (MemRead_in ? LD: (MemWrite_in ? ST: RDY))|
                                {5{state_LD }} & (Mem_Req_Ready ? RDW : LD)|
                                {5{state_RDW}} & (Read_data_Valid ? RDY : RDW)|
                                {5{state_ST }} & (Mem_Req_Ready ? RDY : ST)|
                                {5{state_RDY}} & (Ready_go ? WT : RDY); // 等待释放

        /* Third stage */
        // mem
        assign MemRead   = state_LD;
        assign MemWrite  = state_ST;
        assign Read_data_Ready = state_RDW || rst;
        assign MEM_ready = state_RDY;

	/*======================================================================================================*/
	/*		                                LOAD						        */
	/*======================================================================================================*/
        reg [31:0] MDR;
        // state_RDW && Read_data_valid时更新MDR
        always @(posedge clk) begin
                if      (rst)                           begin MDR <= 32'b0;     end
                else if (state_RDW && Read_data_Valid)  begin MDR <= Read_data; end
                else                                    begin MDR <= MDR;       end
        end

        wire addr_mod0, addr_mod1, addr_mod2, addr_mod3;
        wire b, h, w, u;
        wire [31:0] aligned_data;

        assign addr_mod0 = (result[1:0] == 2'b00);
	assign addr_mod1 = (result[1:0] == 2'b01);
	assign addr_mod2 = (result[1:0] == 2'b10);
	assign addr_mod3 = (result[1:0] == 2'b11);

        assign b = b_h_w_u[3];
        assign h = b_h_w_u[2];
        assign w = b_h_w_u[1];
        assign u = b_h_w_u[0];

	assign aligned_data = 	{32{b}} &      ({32{addr_mod0}} & {{24{MDR[ 7] && !u}}, MDR[ 7: 0]} |
						{32{addr_mod1}} & {{24{MDR[15] && !u}}, MDR[15: 8]} |
						{32{addr_mod2}} & {{24{MDR[23] && !u}}, MDR[23:16]} |
						{32{addr_mod3}} & {{24{MDR[31] && !u}}, MDR[31:24]} )|
				{32{h}} &      ({32{addr_mod0}} & {{16{MDR[15] && !u}}, MDR[15: 0]} |
						{32{addr_mod2}} & {{16{MDR[31] && !u}}, MDR[31:16]} )|
				{32{w}} &       MDR;
        
        // 寄存器写回数据选择
        assign rf_wdata = MemRead_in ? aligned_data : result;

	/*======================================================================================================*/
	/*		                                STORE						        */
	/*======================================================================================================*/
        assign MemWriteStrb =   {4{b}} &       ({4{addr_mod0}} & 4'b0001 |        
                                                {4{addr_mod1}} & 4'b0010 |	
                                                {4{addr_mod2}} & 4'b0100 |	
                                                {4{addr_mod3}} & 4'b1000 )|
                                {4{h}} &       ({4{addr_mod0}} & 4'b0011 |        	
                                                {4{addr_mod2}} & 4'b1100 )|
                                {4{w}} &         4'b1111;
        
        // #MemAddress、WriteData 在外部传递给mem

endmodule
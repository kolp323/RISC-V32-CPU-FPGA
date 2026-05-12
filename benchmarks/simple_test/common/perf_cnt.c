#include "perf_cnt.h"
#define cnt_0_addr  0x60010000
#define cnt_1_addr  0x60010008
#define cnt_2_addr  0x60011000
#define cnt_3_addr  0x60011008
#define cnt_4_addr  0x60012000
#define cnt_5_addr  0x60012008
#define cnt_6_addr  0x60013000
#define cnt_7_addr  0x60013008
#define cnt_8_addr  0x60014000
#define cnt_9_addr  0x60014008
#define cnt_10_addr 0x60015000
#define cnt_11_addr 0x60015008
#define cnt_12_addr 0x60016000
#define cnt_13_addr 0x60016008
#define cnt_14_addr 0x60017000
#define cnt_15_addr 0x60017008
unsigned long _uptime() {
  // TODO [COD]
  //   You can use this function to access performance counter related with time or cycle.
  volatile unsigned long *cycle_count = (volatile unsigned long *)cnt_0_addr;
  return *cycle_count;
}
unsigned long _ins() {
  volatile unsigned long *ins_counter = (volatile unsigned long *)cnt_1_addr;
  return *ins_counter;
}

unsigned long _branch() {
  volatile unsigned long *branch_counter = (volatile unsigned long *)cnt_2_addr;
  return *branch_counter;
}

unsigned long _brch_sucs() {
  volatile unsigned long *brch_sucs_counter = (volatile unsigned long *)cnt_3_addr;
  return *brch_sucs_counter;
}

unsigned long _jump() {
  volatile unsigned long *jump_counter = (volatile unsigned long *)cnt_4_addr;
  return *jump_counter;
}

unsigned long _MemRead() {
  volatile unsigned long *MemRead_counter = (volatile unsigned long *)cnt_5_addr;
  return *MemRead_counter;
}

unsigned long _MemWrite() {
  volatile unsigned long *MemWrite_counter = (volatile unsigned long *)cnt_6_addr;
  return *MemWrite_counter;
}

unsigned long _IF() {
  volatile unsigned long *IF_counter = (volatile unsigned long *)cnt_7_addr;
  return *IF_counter;
}

unsigned long _IW() {
  volatile unsigned long *IW_counter = (volatile unsigned long *)cnt_8_addr;
  return *IW_counter;
}

unsigned long _LD() {
  volatile unsigned long *LD_counter = (volatile unsigned long *)cnt_9_addr;
  return *LD_counter;
}
unsigned long _RDW() {
  volatile unsigned long *RDW_counter = (volatile unsigned long *)cnt_10_addr;
  return *RDW_counter;
}
unsigned long _ST() {
  volatile unsigned long *ST_counter = (volatile unsigned long *)cnt_11_addr;
  return *ST_counter;
}

unsigned long _nop() {
  volatile unsigned long *nop_counter = (volatile unsigned long *)cnt_12_addr;
  return *nop_counter;
}
unsigned long _mov_sucs() {
  volatile unsigned long *mov_sucs_counter = (volatile unsigned long *)cnt_13_addr;
  return *mov_sucs_counter;
}
unsigned long _RF_Write() {
  volatile unsigned long *RFW_counter = (volatile unsigned long *)cnt_14_addr;
  return *RFW_counter;
}

void bench_prepare(Result *res) {
  // TODO [COD]
  //   Add preprocess code, record performance counters' initial states.
  //   You can communicate between bench_prepare() and bench_done() through
  //   static variables or add additional fields in `struct Result`
  res->msec      = _uptime();
	res->ins       = _ins();
	res->branch    = _branch();
	res->brch_sucs = _brch_sucs();
	res->jump      = _jump();
	res->MemR      = _MemRead();
	res->MemW      = _MemWrite();
	res->IF        = _IF();
	res->IW        = _IW();
	res->LD        = _LD();
	res->RWD       = _RDW();
	res->ST        = _ST();
	res->nop       = _nop(); // in RISC-V: J_type:JAL
	res->mov_sucs  = _mov_sucs();
	res->RFW       = _RF_Write();
}

void bench_done(Result *res) {
  // TODO [COD]
  //  Add postprocess code, record performance counters' current states.
  // int cycle_count = 
  res->msec      = _uptime()    - res->msec;
	res->ins       = _ins()       - res->ins;
	res->branch    = _branch()    - res->branch;
	res->brch_sucs = _brch_sucs() - res->brch_sucs;
	res->jump      = _jump()      - res->jump;
	res->MemR      = _MemRead()   - res->MemR;
	res->MemW      = _MemWrite()  - res->MemW;
	res->IF        = _IF()        - res->IF;
	res->IW        = _IW()        - res->IW;
	res->LD        = _LD()        - res->LD;
	res->RWD       = _RDW()       - res->RWD;
	res->ST        = _ST()        - res->ST;
	res->nop       = _nop()       - res->nop;
	res->mov_sucs  = _mov_sucs()  - res->mov_sucs;
	res->RFW       = _RF_Write()  - res->RFW;
}


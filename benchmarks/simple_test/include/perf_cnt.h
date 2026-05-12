
#ifndef __PERF_CNT__
#define __PERF_CNT__

#ifdef __cplusplus
extern "C" {
#endif

typedef struct Result {
	int pass;
	unsigned long msec      ;
	unsigned long ins       ;
	unsigned long branch    ;
	unsigned long brch_sucs ;
	unsigned long jump      ;
	unsigned long MemR      ;
	unsigned long MemW      ;
	unsigned long IF        ;
	unsigned long IW        ;
	unsigned long LD        ;
	unsigned long RWD       ;
	unsigned long ST        ;
	unsigned long nop       ;
	unsigned long mov_sucs  ;
	unsigned long RFW       ;
} Result;

void bench_prepare(Result *res);
void bench_done(Result *res);

#endif

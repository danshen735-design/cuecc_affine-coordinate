#pragma once
#include<cstdint>
using u64 = std::uint64_t;
#include <cuda_runtime.h>
//下记B=2^64

//计算a+b+carry模B,和是否进位
__forceinline__  __device__ bool u64Add(u64*output,const u64 a,const u64 b,const u64 carry )
{
	u64 carry1 = 0;
	u64 sum = a + b;
	if (a > sum)
		carry1 = carry1 + 1;
	u64 sum2 = sum + carry;
	if (sum2 < sum)
		carry1 = carry1 + 1;
	*output = sum2;
	return carry1 != 0;
}
//计算a-b-borrow模B,和是借位
__forceinline__ __device__ bool u64Sub(u64* output, const u64 a, const u64 b,const u64 borrow) 
{
	u64 borrow1 = 0;
	u64 sub = a - b;
	if (a < b)
		borrow1 = borrow1 + 1;
	u64 sub2 = sub -borrow;
	if (sub2>sub)
		borrow1 = borrow1 + 1;
	*output = sub2;
	return borrow1 != 0;
}
//计算a*b+carry 数学上得到的一个128位整数 把前64位作为返回值 后64位作为output
__forceinline__ __device__ u64 u64Mul(u64* output, const u64 a, const u64 b,const u64 carry) 
{
	u64 low = a * b;
	u64 high = __umul64hi(a, b);
	u64 oldLow = low;
	low += carry;

	if (low < oldLow) {
		high++;
	}

	*output = low;

	return high;
}
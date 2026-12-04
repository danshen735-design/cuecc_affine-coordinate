#pragma once
#include"u64.cuh"


__forceinline__ __device__ void u256Copy(u64 output[4], const u64 a[4]) //形参 const u64 a[4] 实际等价于 const u64* a：C / C++ 规定数组作为函数参数时会退化为指针
{
    for (int i = 0; i < 4; ++i) 
    {
        output[i] = a[i];
    }
}

__forceinline__ __device__ void u512Copy(u64 output[8], const u64 a[8]) 
{
    for (int i = 0; i < 8; ++i) 
    {
        output[i] = a[i];
    }
}

__forceinline__ __device__ void u256SetZero(u64 a[4]) 
{
    for (int i = 0; i < 4; ++i) 
    {
        a[i] = 0;
    }
}

__forceinline__ __device__ void u512SetZero(u64 a[8])
{
    for (int i = 0; i < 8; ++i)
    {
        a[i] = 0;
    }
}


__forceinline__ __device__ void u256Extend(u64 output[8], const u64 a[4]) 
{
    u64 result[8];

    u256SetZero(result + 4);
    u256Copy(result, a);

    u512Copy(output, result);
}

__forceinline__ __device__ bool u256GetBit(const u64 a[4], const int index) 
{
    return (a[index / 64] >> (index % 64)) & 1;// &（按位与）：必须“双 1”才得 1
}

__forceinline__ __device__ bool u512GetBit(const u64 a[8], const int index) 
{
    return (a[index / 64] >> (index % 64)) & 1;
}


__forceinline__ __device__ void u256SetBit(u64 output[4], const int index,const bool value) 
{
    if (value) {
        output[index / 64] |= 1ULL << (index % 64);
    }
    else {
        output[index / 64] &= ~(1ULL << (index % 64));
    }
}

__forceinline__ __device__ void u512SetBit(u64 a[8], const int index,const bool value) 
{
    if (value) {
        a[index / 64] |= 1ULL << (index % 64);
    }
    else {
        a[index / 64] &= ~(1ULL << (index % 64));
    }
}

__forceinline__ __device__ void u256LShift1(u64 a[4]) 
{
    for (int i = 2; i >= 0; --i) 
    {
        a[i + 1] = (a[i + 1] << 1) | (a[i] >> 63);//|（按位或）：只要“有 1”就得 1
    }
    a[0] <<= 1;
}

__forceinline__ __device__ void u512LShift1(u64 a[8]) 
{
    for (int i = 6; i >= 0; --i) 
    {
        a[i + 1] = (a[i + 1] << 1) | (a[i] >> 63);
    }
    a[0] <<= 1;
}

__forceinline__ __device__ void u256RShift1(u64 a[4]) 
{
    for (int i = 0; i < 3; ++i) 
    {
        a[i] = (a[i] >> 1) | (a[i + 1] << 63);
    }
    a[3] >>= 1;
}

__forceinline__ __device__ bool u256IsOdd(const u64 a[4]) 
{ return a[0] & 1; }

__forceinline__ __device__ bool u256IsZero(const u64 a[4]) 
{
    for (int i = 0; i < 4; ++i) 
    {
        if (a[i] != 0) {
            return false;
        }
    }
    return true;
}

__forceinline__ __device__ int u256Compare(const u64 a[4], const u64 b[4]) 
{
    for (int i = 3; i >= 0; --i) 
    {
        if (a[i] > b[i]) 
        {
            return 1;
        }
        else if (a[i] < b[i]) 
        {
            return -1;
        }
    }

    return 0;
}

__forceinline__ __device__ int u512Compare(const u64 a[8], const u64 b[8]) 
{
    for (int i = 7; i >= 0; --i) 
    {
        if (a[i] > b[i]) 
        {
            return 1;
        }
        else if (a[i] < b[i]) 
        {
            return -1;
        }
    }

    return 0;
}

__forceinline__ __device__ bool u256Add(u64 output[4], const u64 a[4],const u64 b[4]) 
{
    

    u64 carry = 0;

    for (int i = 0; i < 4; ++i) 
    {
        carry = u64Add(&output[i], a[i], b[i], carry);
    }

    

    return carry;
}

__forceinline__ __device__ bool u256Sub(u64 output[4], const u64 a[4],const u64 b[4]) 
{
    

    u64 borrow = 0;

    for (int i = 0; i < 4; ++i) 
    {
        borrow = u64Sub(&output[i], a[i], b[i], borrow);
    }

    

    return borrow;
}

__forceinline__ __device__ bool u512Sub(u64 output[8], const u64 a[8],const u64 b[8]) 
{
    u64 borrow = 0;

    for (int i = 0; i < 8; ++i) 
    {
        borrow = u64Sub(&output[i], a[i], b[i], borrow);
    }

    return borrow;
}

__forceinline__ __device__ u64 u256MulWithU64(u64 output[4], const u64 a[4],const u64 b, u64 carry)
{
    for (int i = 0; i < 4; ++i) 
    {
        carry = u64Mul(&output[i], a[i], b, carry);
    }
    return carry;
}
__forceinline__ __device__ void u256Mul(
    u64 output[8],
    const u64 a[4],
    const u64 b[4])
{
    // 1. 先把 8 个输出格子全清零
   
    u512SetZero(output);
    
    // 2. 外层循环：b 有 4 个格子，分 4 轮乘
    for (int j = 0; j < 4; ++j) 
    {
        u64 prod[4]{};
        // 算 a * b[j]，低 4 格在 prod[0..3]，第 5 格进位在 mul_carry
        u64 mul_carry = u256MulWithU64(prod, a, b[j], 0);

        // 3. 内层循环：把 prod[0..3] 错位 j 格加到 output 上
        u64 add_carry = 0;
        for (int i = 0; i < 4; ++i) {
            add_carry = u64Add(&output[j + i], output[j + i], prod[i], add_carry);
        }

        // 4. 把 mul_carry 和 add_carry 依次加进 output[j + 4]，溢出则往后传
        u64 c1 = u64Add(&output[j + 4], output[j + 4], mul_carry, 0);
        for (int k = j + 5; k < 8 && c1 != 0; ++k) {
            c1 = u64Add(&output[k], output[k], c1, 0);
        }

        u64 c2 = u64Add(&output[j + 4], output[j + 4], add_carry, 0);
        for (int k = j + 5; k < 8 && c2 != 0; ++k) {
            c2 = u64Add(&output[k], output[k], c2, 0);
        }
    }
}
__forceinline__ __device__ void u256Div(u64 quotient[4], u64 remainder[4], const u64 dividend[4],const u64 divisor[4]) 
{
    u64 quotientAndRemainder[8] = { };

    u256SetZero(quotientAndRemainder + 4);
    u256Copy(quotientAndRemainder, dividend);

    for (int i = 255; i >= 0; --i) 
    {
        u512LShift1(quotientAndRemainder);

        u64* q = quotientAndRemainder;
        u64* r = quotientAndRemainder + 4;

        if (u256Compare(r, divisor) >= 0) 
        {
            u64 temp[4];
            u256Sub(temp, r, divisor);
            u256SetBit(q, 0, 1);
            u256Copy(r, temp);
        }
    }

    u256Copy(quotient, quotientAndRemainder);
    u256Copy(remainder, quotientAndRemainder + 4);
}

__forceinline__ __device__ void u512Div(u64 quotient[8], u64 remainder[8],const u64 dividend[8],const u64 divisor[8])
{
    u512SetZero(quotient);
    u512SetZero(remainder);

    for (int i = 511; i >= 0; --i) 
    {
        u512LShift1(remainder);
        u512SetBit(remainder, 0, u512GetBit(dividend, i));

        if (u512Compare(remainder, divisor) >= 0) 
        {
            u512Sub(remainder, remainder, divisor);
            u512SetBit(quotient, i, 1);
        }
    }
}




//以下都是模运算
__forceinline__ __device__ void u256ModP(u64 output[4], const u64 a[4],const u64 p[4])
{
    u64 quotient[4] = { 0 };
    u64 remainder[4] = { 0 };

    u256Div(quotient, remainder, a, p);

    u256Copy(output, remainder);
}

__forceinline__ __device__ void u512ModU256P(u64 output[4], const u64 a[8],const u64 p[4])
{
    u64 quotient[8] = { 0 };
    u64 outputExtended[8] = { 0 };
    u64 pExtended[8] = { 0 };

    u256Extend(pExtended, p);

    u512Div(quotient, outputExtended, a, pExtended);

    u256Copy(output, outputExtended);
}

__forceinline__ __device__ void u256AddModP(u64 output[4], const u64 a[4],const u64 b[4], const u64 p[4])
{
    u64 added[4];
    int carry = u256Add(added, a, b);

    u64 extended[8];
    u256Extend(extended, added);

    if (carry) 
    {
        extended[4] = 1;
    }

    u512ModU256P(output, extended, p);
}

__forceinline__ __device__ void u256SubModP(u64 output[4], const u64 a[4],const u64 b[4], const u64 p[4])
{
    u64 aMod[4];
    u64 bMod[4];
    u256ModP(aMod, a, p);
    u256ModP(bMod, b, p);

    u64 diff[4] = { 0 };
    u64 borrow = 0;
    for (int i = 0; i < 4; ++i)
    {
        borrow = u64Sub(&diff[i], aMod[i], bMod[i], borrow);
    }

    if (borrow)
    {
        u64 sum[4];
        u256Add(sum, diff, p);
        u256Copy(output, sum);
    }
    else 
    {
        u256Copy(output, diff);
    }
}
__forceinline__ __device__ void u256MulModP(u64 output[4], const u64 a[4], const u64 b[4], const u64 p[4]) 
{

    u64 multiplied[8];
    u256Mul(multiplied, a, b);

    u64 result[4];
    u512ModU256P(result, multiplied, p);

    u256Copy(output, result);
}

__forceinline__ __device__ void u256PowModP(u64 output[4], const u64 a[4], const u64 b[4], const u64 p[4])
{
    u64 result[4] = { 1 };

    u64 aModP[4];
    u256ModP(aModP, a, p);

    if (u256IsZero(aModP)) 
    {

        u256SetZero(result);
    }
    else {
        u64 bCopy[4];
        u256Copy(bCopy, b);

        for (int i = 0; i < 256; ++i) {
            if (u256GetBit(bCopy, i)) {
                u256MulModP(result, result, aModP, p);
            }

            u256MulModP(aModP, aModP, aModP, p);
        }
    }

    u256Copy(output, result);
}

__forceinline__ __device__ void u256InvModP(u64 output[4], const u64 a[4],const u64 p[4])
{
    const u64 two[4] = { 2, 0, 0, 0 };
    u64 pMinus2[4];
    u256Sub(pMinus2, p, two);
    u256PowModP(output, a, pMinus2, p);
}
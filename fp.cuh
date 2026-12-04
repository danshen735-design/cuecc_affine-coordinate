#pragma once
#include"u256.cuh"
//约定 fp.cuh 里的域元素始终处于 [0, p - 1]

__forceinline__ __device__ void fpAdd(u64 output[4], const u64 a[4],const u64 b[4], const u64 p[4])
{u256AddModP(output,a, b, p);}

__forceinline__ __device__ void fpSub(u64 output[4], const u64 a[4],const u64 b[4], const u64 p[4]) 
{u256SubModP(output, a, b, p);}

__forceinline__ __device__ void fpMul(u64 output[4], const u64 a[4],const u64 b[4], const u64 p[4]) 
{u256MulModP(output, a, b, p);}

__forceinline__ __device__ void fpPow(u64 output[4], const u64 a[4],const u64 b[4], const u64 p[4]) 
{u256PowModP(output, a, b, p);}

__forceinline__ __device__ void fpInv(u64 output[4], const u64 a[4],const u64 p[4])
{u256InvModP(output, a, p);}

__forceinline__ __device__ void fpDiv(u64 output[4], const u64 a[4],const u64 b[4], const u64 p[4])
{
    u64 inversed[4];
    fpInv(inversed, b, p);
    fpMul(output, inversed, a, p);
}

__forceinline__ __device__ void fpNeg(u64 output[4], const u64 a[4],const u64 p[4]) 
{fpSub(output, p, a, p);}

__forceinline__ __device__ bool fpIsZero(const u64 a[4]) 
{ return u256IsZero(a);}

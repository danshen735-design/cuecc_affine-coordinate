#pragma once
#include"u256.cuh"
#include"fp.cuh"

struct Point
{
    u64 x[4];
    u64 y[4];
} ;
//secp256k1 是 y^2= x^3 + 7  因此(0,0)不在曲线上 我们用(0,0)表示无穷远点
//默认输入坐标 p->x、p->y、q->x、q->y 都已经规约到模 prime 后的规范区间 [0, prime - 1]
__forceinline__ __device__ void pointSetZero(Point* output) 
{
    u256SetZero(output->x);
    u256SetZero(output->y);
}

__forceinline__ __device__ bool pointIsZero(const Point* output) 
{
    return fpIsZero(output->x) && fpIsZero(output->y);
}

__forceinline__ __device__ bool pointEqual(const Point* p, const Point* q) 
{
    return u256Compare(p->x, q->x) == 0 && u256Compare(p->y, q->y) == 0;
}

__forceinline__ __device__ void pointCopy(Point* output, const Point* p) 
{
    u256Copy(output->x, p->x);
    u256Copy(output->y, p->y);
}

__forceinline__ __device__ void pointAdd(Point* output, 
                                        const Point* p,
                                        const Point* q, 
                                        const u64 prime[4],
                                        const u64 a[4], 
                                        const u64 b[4])
{
    (void)a; 
    (void)b;//告诉编译器“我知道这两个参数没用到，别报未使用参数警告”的惯用写法。
    if (pointIsZero(p)) //p为O
    {
        pointCopy(output, q);

        return;
    }
    else if (pointIsZero(q))//q为O 
    {
        pointCopy(output, p);

        return;
    }
    else if (u256Compare(p->x, q->x) == 0&& !(pointEqual( p, q) ) )//p==-q
    {
        
            pointSetZero(output);

            return;
        
    }

    u64 s[4];
    if (pointEqual(p, q)) 
    {
       

        u64 sqX[4], twoY[4], num[4];
        fpMul(sqX, p->x, p->x, prime);
        fpAdd(twoY, p->y, p->y, prime);

        fpAdd(num, sqX, sqX, prime); // 2 * xP^2
        fpAdd(num, num, sqX, prime); // 3 * xP^2
        fpDiv(s, num, twoY, prime);
    }
    else
    {
        u64 dx[4], dy[4];
        fpSub(dx, q->x, p->x, prime);
        fpSub(dy, q->y, p->y, prime);
        fpDiv(s, dy, dx, prime);
    }
    
    Point temp;
    u64 tmp[4];

    // x3 = s^2 - xP - xQ (mod prime)
    fpMul(tmp, s, s, prime);
    fpSub(tmp, tmp, p->x, prime);
    fpSub(temp.x, tmp, q->x, prime);

    // y3 = s * (xP - x3) - yP (mod prime)
    fpSub(tmp, p->x, temp.x, prime);
    fpMul(tmp, tmp, s, prime);
    fpSub(temp.y, tmp, p->y, prime);

    pointCopy(output, &temp);
}


__forceinline__ __device__ void pointNeg(Point* output, const Point* p,const u64 prime[4])
{
    u256Copy(output->x, p->x);
    fpNeg(output->y, p->y, prime);
}

__forceinline__ __device__ void pointSub(Point* output, const Point* p, const Point* q, const u64 prime[4],const u64 a[4], const u64 b[4])
{
    Point qNeg;
    pointNeg(&qNeg, q, prime);
    pointAdd(output, p, &qNeg, prime, a, b);
}

__forceinline__ __device__ void pointMul(
    Point* output,
    const Point* p,
    const u64 k[4],
    const u64 prime[4],
    const u64 a[4],
    const u64 b[4])
{
    // 清零输出之前，先保存输入点和标量。
    Point q;
    pointCopy(&q, p);

    u64 scalar[4];
    u256Copy(scalar, k);

    pointSetZero(output);

    if (pointIsZero(&q) || u256IsZero(scalar))
    {
        return;
    }

    for (int i = 0; i < 256; ++i)
    {
        if (u256GetBit(scalar, i))
        {
            Point temp;
            pointCopy(&temp, output);
            pointAdd(output, &temp, &q, prime, a, b);
        }

        Point temp;
        pointCopy(&temp, &q);
        pointAdd(&q, &temp, &temp, prime, a, b);
    }
}

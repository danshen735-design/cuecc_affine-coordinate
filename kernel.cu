#include <cuda_runtime.h>
#include <cstdio>
#include <cstddef>
#include "secp256.cuh"

// One thread per key; four little-endian u64 limbs per key.
__global__ void getPublicKeyByPrivateKeyKernel(
    Point* output,
    const u64 privateKeys[][4],
    int n)
{
    const unsigned int i =
        blockIdx.x * blockDim.x + threadIdx.x;

    if (i < static_cast<unsigned int>(n))
    {
        secp256k1PublicKey(&output[i], privateKeys[i]);
    }
}

// Report CUDA errors.
bool cudaOK(cudaError_t error, const char* operation)
{
    if (error == cudaSuccess)
    {
        return true;
    }

    std::fprintf(
        stderr, "%s: %s\n",
        operation, cudaGetErrorString(error));

    return false;
}

// Host-side check: 1 <= d < ord(G).
bool isValidPrivateKey(const u64 key[4])//判断私钥 key 是否满足椭圆曲线私钥的有效范围
{
    const u64 order[4] = {
        0xBFD25E8CD0364141ULL,
        0xBAAEDCE6AF48A03BULL,
        0xFFFFFFFFFFFFFFFEULL,
        0xFFFFFFFFFFFFFFFFULL
    };

    if ((key[0] | key[1] | key[2] | key[3]) == 0)
    {
        return false;
    }

    for (int i = 3; i >= 0; --i)
    {
        if (key[i] < order[i]) return true;
        if (key[i] > order[i]) return false;
    }

    return false;
}

// Both arrays reside on the CPU.
// Do not use the output if this function returns false.
bool getPublicKeyByPrivateKey(
    Point output[],
    const u64 privateKeys[][4],
    int n)
{
    if (n < 0)
    {
        std::fprintf(stderr, "n must be nonnegative\n");
        return false;
    }

    if (n == 0)
    {
        return true;
    }

    if (!output || !privateKeys)
    {
        std::fprintf(stderr, "null input or output pointer\n");
        return false;
    }

    for (int i = 0; i < n; ++i)
    {
        if (!isValidPrivateKey(privateKeys[i]))
        {
            std::fprintf(
                stderr, "invalid private key at index %d\n", i);

            return false;
        }
    }

    Point* deviceOutput = nullptr;
    u64(*deviceKeys)[4] = nullptr;

    const std::size_t keyBytes =
        static_cast<std::size_t>(n) * sizeof(u64[4]);

    const std::size_t pointBytes =
        static_cast<std::size_t>(n) * sizeof(Point);

    bool ok = false;

    // All failure paths reach the cleanup below.
    do
    {
        if (!cudaOK(
            cudaMalloc(&deviceKeys, keyBytes),
            "allocate keys"))
            break;

        if (!cudaOK(
            cudaMalloc(&deviceOutput, pointBytes),
            "allocate points"))
            break;

        if (!cudaOK(
            cudaMemcpy(
                deviceKeys,
                privateKeys,
                keyBytes,
                cudaMemcpyHostToDevice),
            "copy keys to GPU"))
            break;

        const unsigned int threads = 256;

        const unsigned int blocks =
            (static_cast<unsigned int>(n) + threads - 1)
            / threads;

        getPublicKeyByPrivateKeyKernel << <blocks, threads >> > (
            deviceOutput, deviceKeys, n);

        if (!cudaOK(cudaGetLastError(), "launch kernel"))
            break;

        if (!cudaOK(
            cudaDeviceSynchronize(),
            "execute kernel"))
            break;

        if (!cudaOK(
            cudaMemcpy(
                output,
                deviceOutput,
                pointBytes,
                cudaMemcpyDeviceToHost),
            "copy points to CPU"))
            break;

        ok = true;

    } while (false);

    if (deviceOutput &&
        !cudaOK(cudaFree(deviceOutput), "free points"))
    {
        ok = false;
    }

    if (deviceKeys &&
        !cudaOK(cudaFree(deviceKeys), "free keys"))
    {
        ok = false;
    }

    return ok;
}

// Print the most significant limb first.
void printU256(const u64 value[4])
{
    std::printf("0x");

    for (int i = 3; i >= 0; --i)
    {
        std::printf(
            "%016llx",
            static_cast<unsigned long long>(value[i]));
    }
}

int main()
{
    const int count = 3;

    const u64 privateKeys[count][4] = 
    {
        {1, 0, 0, 0},
        {2, 0, 0, 0},
        {3, 0, 0, 0}
    };

    Point publicKeys[count]{};

    if (!getPublicKeyByPrivateKey(
        publicKeys, privateKeys, count))
    {
        return 1;
    }

    for (int i = 0; i < count; ++i)
    {
        std::printf("key[%d]\nd = ", i);
        printU256(privateKeys[i]);

        std::printf("\nx = ");
        printU256(publicKeys[i].x);

        std::printf("\ny = ");
        printU256(publicKeys[i].y);

        std::printf("\n\n");
    }

    return 0;
}
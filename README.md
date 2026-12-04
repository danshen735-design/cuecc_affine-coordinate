# cuecc_affine-coordinate

基于 CUDA 与 C++ 的 `secp256k1` 椭圆曲线批量公钥生成实现。采用仿射坐标（Affine Coordinates）完成点加与倍点计算，并在 GPU 上并行求解多组私钥对应的公钥坐标 $(x, y)$。

## 文件结构

* `u64.cuh`：64 位无符号整数基础运算封装
* `u256.cuh`：256 位与 512 位无符号大整数算术运算（加、减、乘、除、移位及比较等）
* `fp.cuh`：`secp256k1` 有限域 $\mathbb{F}_p$ 上的模加、模减、模乘、模幂与模逆运算
* `secp256.cuh`：`secp256k1` 曲线参数定义（素数模数 $p$、基点 $G$、群阶 $n$ 等）
* `point.cuh`：仿射坐标系下的椭圆曲线点结构定义、点加、倍点及标量乘法实现
* `kernel.cu`：CUDA 核函数、CPU-GPU 内存分配与数据传输、私钥合法性校验及 `main` 测试入口
* `ecc.sln` / `ecc.vcxproj`：Visual Studio 工程解决方案与项目配置文件

## 环境要求

* 支持 CUDA 的 NVIDIA GPU
* NVIDIA CUDA Toolkit（支持 `nvcc` 编译）
* Visual Studio（Windows 下可直接打开 `ecc.sln` 编译运行）

## 编译与运行

### 方式一：Visual Studio

1. 双击打开 `ecc.sln`。
2. 选择 `Release` 或 `Debug`（`x64` 平台），生成并运行项目。

### 方式二：命令行（`nvcc`）

```bash
nvcc -O3 kernel.cu -o ecc_test
./ecc_test

# NuMAD 叶片可靠性分析接口使用说明

本文档说明如何使用本代码包，将 Sandia NuMAD 的 `examples/optimization/exampleBlade.yaml` 叶片模型封装为可靠性分析算例。代码提供两类极限状态函数：

- **位移失效**：<strong>g<sub>u</sub>(X) = u<sub>allow</sub> − u<sub>max</sub>(X)</strong>
- **强度失效**：<strong>g<sub>s</sub>(X) = 1 − FI<sub>max</sub>(X)</strong>

其中，u<sub>max</sub> 为 NuMAD + ANSYS 计算得到的叶片位移响应，FI<sub>max</sub> 为最大材料失效指数。

---

## 1. 文件组成

本代码包主要包含以下文件。

| 文件名 | 作用 |
|---|---|
| `addNumadPaths.m` | 设置 NuMAD 源码路径、ANSYS 路径以及其他可选设计代码路径 |
| `OPTModel.m` | 算例库入口，定义普通算例 `NE=1`、NuMAD 位移失效算例 `NE=501`、NuMAD 强度失效算例 `NE=502` |
| `ParaStat.m` | 将随机变量的统计参数和分布参数相互转换 |
| `NuMAD_LSF_displacement.m` | 位移失效极限状态函数，计算 \(g_u=u_{\mathrm{allow}}-u_{\max}\) |
| `NuMAD_LSF_strength.m` | 强度失效极限状态函数，计算 \(g_s=1-FI_{\max}\) |
| `NuMAD_Fung_displacement_prob.m` | 供 `Prob.Fung` 调用的位移失效批量接口 |
| `NuMAD_Fung_strength_prob.m` | 供 `Prob.Fung` 调用的强度失效批量接口 |
| `scaleLoadsTable.m` | 对 NuMAD 的 `loadsTable` 进行载荷整体缩放 |
| `cleanNuMADAnsysFiles.m` | 清理上一次 NuMAD/ANSYS 分析生成的临时文件 |
| `buildMasterIfNeeded.m` | 当 `master.db` 不存在时，自动调用 ANSYS 执行 `buildAnsysShell.src` 生成数据库 |

---

## 2. 软件和文件准备

### 2.1 必需软件

使用本代码前，需要安装：

1. MATLAB；
2. NuMAD；
3. ANSYS Mechanical APDL。

本文档对应的 NuMAD 示例模型为：

```text
NuMAD-main/examples/optimization/exampleBlade/exampleBlade.yaml
```

该文件夹中还应包含：

```text
defLoadsTable.mat
failLoadsTable.mat
```

其中：

- `defLoadsTable.mat` 用于位移分析；
- `failLoadsTable.mat` 用于强度失效分析。

---

## 3. 路径配置

打开 `addNumadPaths.m`，检查并修改下面两项路径：

```matlab
numadPath = 'C:\Users\15319\Desktop\NuMAD-main\source';
ansysPath = 'D:\ANSYS Inc\v221\ansys\bin\winx64\ANSYS221.exe';
```

你需要根据自己电脑上的实际安装位置修改，例如：

```matlab
numadPath = 'D:\Software\NuMAD-main\source';
ansysPath = 'C:\Program Files\ANSYS Inc\v221\ansys\bin\winx64\ANSYS221.exe';
```

然后在 MATLAB 中运行：

```matlab
addNumadPaths
```

如果输出：

```text
NuMAD and Design Code path setup complete.
```

说明 NuMAD 路径已经添加成功。

---

## 4. 随机变量定义

当前 NuMAD 算例使用 5 个随机变量：

```matlab
X = [t1, t2, t3, t4, loadScale]
```

含义如下：

| 变量 | 含义 |
|---|---|
| `t1` | 第 1 个选定叶片结构组件的厚度放大系数 |
| `t2` | 第 2 个选定叶片结构组件的厚度放大系数 |
| `t3` | 第 3 个选定叶片结构组件的厚度放大系数 |
| `t4` | 第 4 个选定叶片结构组件的厚度放大系数 |
| `loadScale` | 载荷放大系数 |

默认统计参数在 `OPTModel.m` 中定义为：

```matlab
Prob.Nx = 5;

Prob.mu  = [1.00  1.00  1.00  1.00  1.00];
Prob.cov = [0.05  0.05  0.05  0.05  0.10];
Prob.sd  = Prob.mu .* Prob.cov;
```

即：

- 4 个厚度放大系数的均值为 1.0，变异系数为 0.05；
- 载荷放大系数的均值为 1.0，变异系数为 0.10；
- 默认均服从正态分布。

---

## 5. 算例编号说明

`OPTModel.m` 中定义了两个 NuMAD 可靠性算例。

### 5.1 `NE = 501`：位移失效算例

极限状态函数为：

<strong>g<sub>u</sub>(X) = u<sub>allow</sub> − u<sub>max</sub>(X)</strong>

其中：

- u<sub>allow</sub>：允许最大位移；
- u<sub>max</sub>(X)：当前随机样本下，NuMAD + ANSYS 计算得到的叶片最大位移。

判断准则：

| 条件 | 含义 |
|---|---|
| `g_u > 0` | 位移满足要求，结构安全 |
| `g_u = 0` | 达到位移极限状态 |
| `g_u < 0` | 位移失效 |

在 `OPTModel.m` 中对应代码为：

```matlab
if NE == 501
    Prob.Nx = 5;
    Prob.mu  = [1.00  1.00  1.00  1.00  1.00];
    Prob.cov = [0.05  0.05  0.05  0.05  0.10];
    Prob.sd  = Prob.mu .* Prob.cov;

    for i = 1:Prob.Nx
        Prob.Dist{i} = 'norm';
        Prob.Para{i} = [Prob.mu(i), Prob.sd(i)];
    end

    workDir = 'C:\Users\15319\Desktop\NuMAD-main\examples\optimization\exampleBlade';
    compIDs = [1 2 3 4];
    u_allow = 5.0;

    Prob.Fung = @(x) NuMAD_Fung_displacement_prob(x, workDir, compIDs, u_allow);
    Prob.X0 = Prob.mu;

    Prob = ParaStat(Prob,'StoP');
end
```

### 5.2 `NE = 502`：强度失效算例

极限状态函数为：

<strong>g<sub>s</sub>(X) = 1 − FI<sub>max</sub>(X)</strong>

其中：

- FI<sub>max</sub>(X)：当前随机样本下，NuMAD + ANSYS 得到的最大失效指数。

判断准则：

| 条件 | 含义 |
|---|---|
| `g_s > 0` | 最大失效指数小于 1，结构安全 |
| `g_s = 0` | 达到强度极限状态 |
| `g_s < 0` | 最大失效指数大于 1，强度失效 |

在 `OPTModel.m` 中对应代码为：

```matlab
if NE == 502
    Prob.Nx = 5;
    Prob.mu  = [1.00  1.00  1.00  1.00  1.00];
    Prob.cov = [0.05  0.05  0.05  0.05  0.10];
    Prob.sd  = Prob.mu .* Prob.cov;

    for i = 1:Prob.Nx
        Prob.Dist{i} = 'norm';
        Prob.Para{i} = [Prob.mu(i), Prob.sd(i)];
    end

    workDir = 'C:\Users\15319\Desktop\NuMAD-main\examples\optimization\exampleBlade';
    compIDs = [1 2 3 4];

    Prob.Fung = @(x) NuMAD_Fung_strength_prob(x, workDir, compIDs);
    Prob.X0 = Prob.mu;

    Prob = ParaStat(Prob,'StoP');
end
```

---

## 6. 第一次运行前的检查

### 6.1 检查工作目录

在 MATLAB 中运行：

```matlab
clear; clc;
addNumadPaths;

workDir = 'C:\Users\15319\Desktop\NuMAD-main\examples\optimization\exampleBlade';
cd(workDir);

dir
```

确认该目录下至少有：

```text
exampleBlade.yaml
defLoadsTable.mat
failLoadsTable.mat
```

### 6.2 检查组件编号

当前默认：

```matlab
compIDs = [1 2 3 4];
```

这只是示例编号。正式分析前，应先查看 `exampleBlade.yaml` 中所有结构组件名称：

```matlab
clear; clc;
addNumadPaths;

workDir = 'C:\Users\15319\Desktop\NuMAD-main\examples\optimization\exampleBlade';
cd(workDir);

blade = BladeDef;
blade.readYAML('exampleBlade.yaml');
blade.updateBlade;

fprintf('\n===== Components in exampleBlade =====\n');
for i = 1:numel(blade.components)
    fprintf('%2d: %s\n', i, blade.components(i).name);
end
```

然后根据输出结果，把 `OPTModel.m` 中的：

```matlab
compIDs = [1 2 3 4];
```

改成真正想要随机化的组件编号，例如蒙皮、梁帽、腹板等。

---

## 7. 单点测试

### 7.1 测试位移失效算例

运行：

```matlab
clear; clc;
addNumadPaths;

Prob = OPTModel(501);

x0 = Prob.mu;
g0 = Prob.Fung(x0);

fprintf('Displacement case: g0 = %.6f\n', g0);
```

如果程序正常，会在命令行输出类似：

```text
===== NuMAD displacement sample 1 / 1 =====
X = ...
u_max = ... m, g = ...
Displacement case: g0 = ...
```

### 7.2 测试强度失效算例

运行：

```matlab
clear; clc;
addNumadPaths;

Prob = OPTModel(502);

x0 = Prob.mu;
g0 = Prob.Fung(x0);

fprintf('Strength case: g0 = %.6f\n', g0);
```

如果程序正常，会在命令行输出类似：

```text
===== NuMAD strength sample 1 / 1 =====
X = ...
FImax = ..., g = ...
Strength case: g0 = ...
```

---

## 8. 批量样本测试

你的可靠性程序通常会一次传入多个样本，因此建议在正式计算前测试批量输入。

### 8.1 位移算例批量测试

```matlab
clear; clc;
addNumadPaths;

Prob = OPTModel(501);

Xtest = [
    1.00 1.00 1.00 1.00 1.00
    0.95 0.95 0.95 0.95 1.10
    0.90 0.90 0.90 0.90 1.20
];

G = Prob.Fung(Xtest);

disp(G);
```

### 8.2 强度算例批量测试

```matlab
clear; clc;
addNumadPaths;

Prob = OPTModel(502);

Xtest = [
    1.00 1.00 1.00 1.00 1.00
    0.95 0.95 0.95 0.95 1.10
    0.90 0.90 0.90 0.90 1.20
];

G = Prob.Fung(Xtest);

disp(G);
```

一般来说，如果厚度降低、载荷增大，则：

- 位移 \(u_{\max}\) 会增大；
- 失效指数 \(FI_{\max}\) 会增大；
- 极限状态函数值 \(g\) 会减小。

如果这个趋势正确，说明模型接口基本合理。

---

## 9. 代码运行流程

每次调用 `Prob.Fung(X)` 时，程序内部会执行以下流程：

```text
输入随机变量 X
       ↓
判断 X 是否为单样本或多样本
       ↓
逐个样本调用 NuMAD_LSF_displacement 或 NuMAD_LSF_strength
       ↓
读取 exampleBlade.yaml
       ↓
根据 X 修改选定组件厚度
       ↓
调用 blade.updateBlade
       ↓
清理旧 ANSYS 文件
       ↓
调用 blade.generateShellModel('ansys',0)
       ↓
检查 buildAnsysShell.src 中是否包含 SECTYPE / SECNUM
       ↓
生成或检查 master.db
       ↓
读取 defLoadsTable.mat 或 failLoadsTable.mat
       ↓
按 loadScale 缩放载荷
       ↓
调用 mainAnsysAnalysis 进行 ANSYS 分析
       ↓
读取位移或失效指数结果
       ↓
返回极限状态函数值 g
```

---

## 10. 位移失效函数说明

`NuMAD_LSF_displacement.m` 的主要任务是计算：

\[
g_u(X)=u_{\mathrm{allow}}-u_{\max}(X)
\]

其中 `u_max` 当前采用**叶尖位移**计算：

```matlab
Ux = defMat(end,1);
Uy = defMat(end,2);
Uz = defMat(end,3);

Uabs = sqrt(Ux.^2 + Uy.^2 + Uz.^2);
```

如果想改为全展向最大位移，可以将其改为：

```matlab
Ux = defMat(:,1);
Uy = defMat(:,2);
Uz = defMat(:,3);

Uabs = sqrt(Ux.^2 + Uy.^2 + Uz.^2);
u_max = max(Uabs);
```

---

## 11. 强度失效函数说明

`NuMAD_LSF_strength.m` 的主要任务是计算：

\[
g_s(X)=1-FI_{\max}(X)
\]

其中最大失效指数通过如下方式提取：

```matlab
FImax = 0;

for i = 1:length(ansysResult.failure)
    FImax = max(FImax, max(ansysResult.failure{i},[],'all'));
end
```

当前使用的强度准则为 Tsai-Wu：

```matlab
failConfig.analysisFlags.failure = 'TWSI';
```

---

## 12. 载荷缩放说明

`scaleLoadsTable.m` 会对 `loadsTable` 中以下字段进行缩放：

```matlab
Fxb, Fyb, Fzb, Mxb, Myb, Mzb
```

因此：

```matlab
loadScale = 1.0
```

表示使用原始载荷；

```matlab
loadScale = 1.2
```

表示所有力和力矩放大 20%；

```matlab
loadScale = 0.8
```

表示所有力和力矩减小 20%。

---

## 13. 结果文件清理说明

`cleanNuMADAnsysFiles.m` 会删除上一次分析生成的临时文件，包括：

```text
master.db
buildAnsysShell.src
bladeAnalysis-Load*.rst
bladeAnalysis-Load*.db
ansysAnalysis.mac
ansysAnalysisEcho.out
results_*.out
forces.src
file.lock
```

这样可以避免程序读取旧的 ANSYS 数据库或旧结果。

---

## 14. 常见问题与解决方法

### 14.1 `ansysPath 不正确`

报错示例：

```text
ansysPath 不正确，请检查 addNumadPaths.m 中 ANSYS 路径。
```

解决方法：

打开 `addNumadPaths.m`，检查：

```matlab
ansysPath = 'D:\ANSYS Inc\v221\ansys\bin\winx64\ANSYS221.exe';
```

确认该 `.exe` 文件真实存在。

可在 MATLAB 中测试：

```matlab
global ansysPath
disp(ansysPath)
exist(ansysPath,'file')
```

如果返回 `2`，说明文件存在；如果返回 `0`，说明路径错误。

---

### 14.2 `buildAnsysShell.src 中没有 SECTYPE/SECNUM`

报错示例：

```text
buildAnsysShell.src 中没有 SECTYPE/SECNUM，说明壳单元截面没有生成。
```

解决方法：

1. 确认正在使用 `examples/optimization/exampleBlade/exampleBlade.yaml`；
2. 确认 `blade.components` 中存在有效组件；
3. 确认选定的 `compIDs` 没有把组件厚度改成 0 或负值；
4. 运行以下代码检查 section 命令数量：

```matlab
txt = upper(fileread('buildAnsysShell.src'));

fprintf('SECTYPE count = %d\n', count(txt,'SECTYPE'));
fprintf('SECDATA count = %d\n', count(txt,'SECDATA'));
fprintf('SECNUM  count = %d\n', count(txt,'SECNUM'));
```

这些数量不应为 0。

---

### 14.3 `master.db` 没有生成

如果出现：

```text
ANSYS 已运行，但没有生成 master.db
```

可以手动打开 ANSYS Mechanical APDL，将工作目录设为 `exampleBlade` 文件夹，然后输入：

```apdl
/INPUT,buildAnsysShell,src
SAVE
FINISH
```

之后回到 MATLAB 检查：

```matlab
dir master.db
```

---

### 14.4 ANSYS 无限循环

如果使用原始 NuMAD 的 `mainAnsysAnalysis.m`，其中可能有如下循环：

```matlab
while 1
    [status,~] = system(ansys_call)
    if status==0
        break;
    end
    pause(3);
end
```

当 ANSYS 调用失败时，这段代码会一直重复运行。建议将其改成有限重试或直接报错。例如：

```matlab
[status, cmdout] = system(ansys_call);

disp(cmdout)

if status ~= 0
    error('ANSYS 调用失败，请检查 ansysAnalysisEcho.out。');
end
```

这样可以避免无限循环。

---

### 14.5 `results_deflection-*.out` 不存在

如果 MATLAB 报错：

```text
txt2mat no such file or directory
```

通常说明 ANSYS 求解失败，导致位移结果文件没有生成。

应先查看：

```matlab
type ansysAnalysisEcho.out
```

并搜索：

```matlab
txt = fileread('ansysAnalysisEcho.out');
strfind(upper(txt),'ERROR')
```

如果 ANSYS 日志中出现：

```text
Shell element does not have a valid section ID or real constants
```

说明 `master.db` 中壳单元截面定义有问题，应回到第 14.2 节检查 `SECTYPE/SECNUM`。

---

## 15. 接入可靠性分析程序

在你的可靠性分析主程序中，可以这样调用。

### 15.1 位移失效

```matlab
NE = 501;
Prob = OPTModel(NE);

G = Prob.Fung(X);
```

其中 `X` 可以是：

```matlab
X = [1.0 1.0 1.0 1.0 1.0];
```

也可以是批量样本：

```matlab
X = [
    1.00 1.00 1.00 1.00 1.00
    0.95 0.95 0.95 0.95 1.10
    0.90 0.90 0.90 0.90 1.20
];

G = Prob.Fung(X);
```

### 15.2 强度失效

```matlab
NE = 502;
Prob = OPTModel(NE);

G = Prob.Fung(X);
```

---

## 16. 后续建议

初期建议按照以下顺序推进：

1. 先运行 `Prob = OPTModel(501); Prob.Fung(Prob.mu);`；
2. 再运行 `Prob = OPTModel(502); Prob.Fung(Prob.mu);`；
3. 确认单点样本能够跑通；
4. 再测试 3 个批量样本；
5. 最后接入 MCS、子集模拟或 HMC 子集模拟。

对于正式可靠性分析，建议先用较粗网格调试，例如：

```matlab
blade.mesh = 0.6;
```

确认程序稳定后，再逐步改为：

```matlab
blade.mesh = 0.4;
blade.mesh = 0.3;
```

网格越细，计算精度越高，但每次极限状态函数调用的时间也越长。

---

## 17. 最小测试脚本

可以新建 `run_NuMAD_reliability_test.m`：

```matlab
clear; clc;
addNumadPaths;

%% 位移失效测试
Prob_u = OPTModel(501);
x0 = Prob_u.mu;
g_u = Prob_u.Fung(x0);

fprintf('\nDisplacement limit-state value: g_u = %.6f\n', g_u);

%% 强度失效测试
Prob_s = OPTModel(502);
x0 = Prob_s.mu;
g_s = Prob_s.Fung(x0);

fprintf('\nStrength limit-state value: g_s = %.6f\n', g_s);

%% 批量样本测试
Xtest = [
    1.00 1.00 1.00 1.00 1.00
    0.95 0.95 0.95 0.95 1.10
    0.90 0.90 0.90 0.90 1.20
];

G_s = Prob_s.Fung(Xtest);

disp('Batch strength limit-state values:');
disp(G_s);
```

运行：

```matlab
run_NuMAD_reliability_test
```

如果位移算例和强度算例均能输出有限的 `g` 值，说明 NuMAD 叶片可靠性分析接口已经建立完成。

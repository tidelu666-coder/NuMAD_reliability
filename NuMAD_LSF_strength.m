function [g, out] = NuMAD_LSF_strength(X, workDir, compIDs)
% NuMAD_LSF_strength
% 强度失效极限状态函数：
%
%     g = 1 - FI_max
%
% X 的建议定义：
% X(1:nComp)      : 结构组件厚度放大系数
% X(nComp + 1)    : 载荷放大系数
%
% 输入：
% workDir  : exampleBlade 文件夹路径
% compIDs  : 需要修改厚度的组件编号，例如 [1 2 3 4]
%
% 输出：
% g        : 极限状态函数值
% out      : 中间结果，包括 FImax、loadScale 等

    cd(workDir);

    nComp = length(compIDs);

    if length(X) ~= nComp + 1
        error('X 的长度应为 length(compIDs)+1。最后一个变量为载荷放大系数。');
    end

    thicknessScale = X(1:nComp);
    loadScale = X(nComp + 1);

    %% 1. 读取基准 blade
    blade = BladeDef;
    blade.readYAML('exampleBlade.yaml');

    blade.mesh = 0.6;       % 初期调试用粗网格
    blade.updateBlade;

    %% 2. 修改组件厚度
    for k = 1:nComp
        cid = compIDs(k);

        cp0 = blade.components(cid).cp;

        if isempty(cp0)
            warning('Component %d 的 cp 为空，跳过该组件。', cid);
            continue;
        end

        if size(cp0,2) < 2
            warning('Component %d 的 cp 列数不足，跳过该组件。', cid);
            continue;
        end

        t0 = cp0(:,2);
        mask = t0 > 0;

        blade.components(cid).cp(mask,2) = t0(mask) * thicknessScale(k);
    end

    blade.updateBlade;

    %% 3. 清理旧文件并生成 ANSYS 壳模型
    cleanNuMADAnsysFiles();

    includeAdhesive = 0;
    meshData = blade.generateShellModel('ansys', includeAdhesive);

    %% 4. 检查 section 是否生成
    txt = upper(fileread('buildAnsysShell.src'));

    if count(txt,'SECTYPE') == 0 || count(txt,'SECNUM') == 0
        error('buildAnsysShell.src 中没有 SECTYPE/SECNUM，说明壳单元截面没有生成。');
    end

    %% 5. 确保 master.db 存在
    buildMasterIfNeeded();

    %% 6. 加载强度失效载荷表
    load('failLoadsTable.mat','loadsTable');

    loadsTable = scaleLoadsTable(loadsTable, loadScale);

    %% 7. 设置强度分析 config
    failConfig = struct();

    failConfig.meshFile = 'master.db';
    failConfig.analysisFileName = 'bladeAnalysis';
    failConfig.np = 1;

    failConfig.analysisFlags.resultantVSspan = 0;
    failConfig.analysisFlags.mass = 0;

    % Tsai-Wu failure index
    failConfig.analysisFlags.failure = 'TWSI';

    %% 8. 调用 ANSYS 分析
    if exist('file.lock','file')
        delete('file.lock');
    end

    ansysResult = mainAnsysAnalysis(blade, meshData, loadsTable, failConfig);

    %% 9. 提取最大失效指数
    FImax = 0;

    for i = 1:length(ansysResult.failure)
        FImax = max(FImax, max(ansysResult.failure{i},[],'all'));
    end

    %% 10. 强度极限状态函数
    g = 1 - FImax;

    %% 11. 输出中间结果
    out.FImax = FImax;
    out.loadScale = loadScale;
    out.thicknessScale = thicknessScale;
end
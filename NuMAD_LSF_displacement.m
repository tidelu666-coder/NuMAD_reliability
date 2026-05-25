function [g, out] = NuMAD_LSF_displacement(X, workDir, compIDs, u_allow)
% NuMAD_LSF_displacement
% 位移失效极限状态函数：
%
%     g = u_allow - u_max
%
% X 的建议定义：
% X(1:nComp)      : 结构组件厚度放大系数
% X(nComp + 1)    : 载荷放大系数
%
% 输入：
% workDir  : exampleBlade 文件夹路径
% compIDs  : 需要修改厚度的组件编号，例如 [1 2 3 4]
% u_allow  : 允许最大位移，单位 m
%
% 输出：
% g        : 极限状态函数值
% out      : 中间结果，包括 u_max、loadScale 等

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

    blade.mesh = 0.3;       % 初期调试用粗网格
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

    %% 6. 加载位移载荷表
    load('defLoadsTable.mat','defLoadsTable');

    defLoadsTable = scaleLoadsTable(defLoadsTable, loadScale);

    %% 7. 设置位移分析 config
    defConfig = struct();

    defConfig.meshFile = 'master.db';
    defConfig.analysisFileName = 'bladeAnalysis';
    defConfig.np = 1;

    defConfig.analysisFlags.resultantVSspan = 0;
    defConfig.analysisFlags.mass = 0;
    defConfig.analysisFlags.deflection = 1;

    %% 8. 调用 ANSYS 分析
    if exist('file.lock','file')
        delete('file.lock');
    end

    ansysResult = mainAnsysAnalysis(blade, meshData, defLoadsTable, defConfig);

    %% 9. 提取最大位移
    u_max = 0;

    for i = 1:length(ansysResult.deflection)

        defMat = ansysResult.deflection{i};

        % Ux = defMat(:,1);
        % Uy = defMat(:,2);
        % Uz = defMat(:,3);
        %% 叶尖位移
        Ux = defMat(end,1);
        Uy = defMat(end,2);
        Uz = defMat(end,3);
        Uabs = sqrt(Ux.^2 + Uy.^2 + Uz.^2);

        u_max = max(u_max, max(Uabs));
    end

    %% 10. 位移极限状态函数
    g = u_allow - u_max;

    %% 11. 输出中间结果
    out.u_max = u_max;
    out.u_allow = u_allow;
    out.loadScale = loadScale;
    out.thicknessScale = thicknessScale;
end
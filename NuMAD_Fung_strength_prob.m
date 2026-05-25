function G = NuMAD_Fung_strength_prob(X, workDir, compIDs)
% NuMAD_Fung_strength_prob
% 用于 Prob.Fung 的 NuMAD 强度失效批量接口
%
% X 可以是：
% 1 × Nx
% 或
% N × Nx
%
% 极限状态函数：
% g = 1 - FImax

    if isvector(X)
        X = X(:).';
    end

    N = size(X,1);
    G = zeros(N,1);

    for i = 1:N

        Xi = X(i,:);

        % 防止厚度或载荷出现非物理值
        if any(Xi(1:end-1) <= 0) || Xi(end) <= 0
            G(i) = -1e6;
            continue;
        end

        fprintf('\n===== NuMAD strength sample %d / %d =====\n', i, N);
        fprintf('X = ');
        disp(Xi);

        [g, out] = NuMAD_LSF_strength(Xi, workDir, compIDs);

        G(i) = g;

        fprintf('FImax = %.6f, g = %.6f\n', out.FImax, g);
    end

end
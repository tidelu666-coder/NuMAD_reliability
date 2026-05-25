function G = NuMAD_Fung_displacement_prob(X, workDir, compIDs, u_allow)
% NuMAD_Fung_displacement_prob
% 用于 Prob.Fung 的 NuMAD 位移失效批量接口
%
% X 可以是：
% 1 × Nx
% 或
% N × Nx
%
% 极限状态函数：
% g = u_allow - u_max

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

        fprintf('\n===== NuMAD displacement sample %d / %d =====\n', i, N);
        fprintf('X = ');
        disp(Xi);

        [g, out] = NuMAD_LSF_displacement(Xi, workDir, compIDs, u_allow);

        G(i) = g;

        fprintf('u_max = %.6f m, g = %.6f\n', out.u_max, g);
    end

end
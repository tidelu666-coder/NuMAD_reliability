function loadsTable2 = scaleLoadsTable(loadsTable, loadScale)
% scaleLoadsTable
% 对 NuMAD 的 loadsTable 进行整体载荷放大或缩小。
%
% loadScale = 1.0 表示原始载荷；
% loadScale = 1.2 表示载荷放大 20%。

    loadsTable2 = loadsTable;

    forceFields = {'Fxb','Fyb','Fzb','Mxb','Myb','Mzb'};

    for i = 1:length(loadsTable2)
        for j = 1:length(forceFields)

            fname = forceFields{j};

            if isfield(loadsTable2{i}, fname)
                loadsTable2{i}.(fname) = loadScale * loadsTable2{i}.(fname);
            end

        end
    end

end
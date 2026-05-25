function buildMasterIfNeeded()
% buildMasterIfNeeded
% 如果 generateShellModel 只写出了 buildAnsysShell.src，
% 但没有生成 master.db，则自动调用 ANSYS APDL 生成 master.db。

    global ansysPath

    if exist('master.db','file')
        return;
    end

    if ~exist('buildAnsysShell.src','file')
        error('没有找到 buildAnsysShell.src，请先运行 blade.generateShellModel(''ansys'',0)。');
    end

    if isempty(ansysPath) || exist(ansysPath,'file') ~= 2
        error('ansysPath 不正确，请检查 addNumadPaths.m 中 ANSYS 路径。');
    end

    script_name = fullfile(pwd,'buildAnsysShell.src');
    script_out  = fullfile(pwd,'buildAnsysShell.out');

    ansys_product = 'ANSYS';

    ansys_call = sprintf('set KMP_STACKSIZE=2048k&& "%s" -b -p %s -i "%s" -o "%s" -np %d', ...
        ansysPath, ansys_product, script_name, script_out, 1);

    fprintf('\n===== Build master.db command =====\n');
    disp(ansys_call);

    [status, cmdout] = system(ansys_call);

    if status ~= 0
        disp(cmdout);
        if exist(script_out,'file')
            type(script_out);
        end
        error('调用 ANSYS 生成 master.db 失败，请检查 buildAnsysShell.out。');
    end

    if ~exist('master.db','file')
        error('ANSYS 已运行，但没有生成 master.db，请检查 buildAnsysShell.out。');
    end

    fprintf('master.db has been generated successfully.\n');
end
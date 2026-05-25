function Prob = OPTModel(NE)
% Definition of problem
if NE==1
     Prob.Nx = 5 ;
     Prob.mu = [   12  12  900 2500 6] ;
     Prob.cov = [ 0.1, 0.1,0.05, 0.05, 0.1];
     Prob.sd = Prob.mu.*Prob.cov ;
     for i=1:Prob.Nx
        Prob.Dist{i}= 'norm';
        Prob.Para{i}= [Prob.mu(i), Prob.sd(i)];
     end
     Prob.Fung = @(x) wingmodel(x);
    Prob = ParaStat(Prob,'StoP');
end

if NE == 501
    % NuMAD exampleBlade - displacement failure
    % Limit-state function:
    % g(X) = u_allow - u_max(X)

    Prob.Nx = 5;

    % X = [t1, t2, t3, t4, loadScale]
    Prob.mu  = [1.00  1.00  1.00  1.00  1.00];
    Prob.cov = [0.05  0.05  0.05  0.05  0.10];
    Prob.sd  = Prob.mu .* Prob.cov;

    for i = 1:Prob.Nx
        Prob.Dist{i} = 'norm';
        Prob.Para{i} = [Prob.mu(i), Prob.sd(i)];
    end

    % NuMAD 工作目录
    workDir = 'C:\Users\15319\Desktop\NuMAD-main\examples\optimization\exampleBlade';

    % 需要修改厚度的组件编号
    % 这里先临时写 [1 2 3 4]，后面你应根据组件名称改成蒙皮、梁帽、腹板等关键组件
    compIDs = [1 2 3 4];

    % 允许最大位移，单位 m
    % 这个值需要根据叶片长度和设计要求调整
    u_allow = 5.0;

    % 极限状态函数
    Prob.Fung = @(x) NuMAD_Fung_displacement_prob(x, workDir, compIDs, u_allow);

    % 初始点
    Prob.X0 = Prob.mu;

    Prob = ParaStat(Prob,'StoP');
end


if NE == 502
    % NuMAD exampleBlade - strength failure
    % Limit-state function:
    % g(X) = 1 - FImax(X)

    Prob.Nx = 5;

    % X = [t1, t2, t3, t4, loadScale]
    Prob.mu  = [1.00  1.00  1.00  1.00  1.00];
    Prob.cov = [0.05  0.05  0.05  0.05  0.10];
    Prob.sd  = Prob.mu .* Prob.cov;

    for i = 1:Prob.Nx
        Prob.Dist{i} = 'norm';
        Prob.Para{i} = [Prob.mu(i), Prob.sd(i)];
    end

    % NuMAD 工作目录
    workDir = 'C:\Users\15319\Desktop\NuMAD-main\examples\optimization\exampleBlade';

    % 需要修改厚度的组件编号
    compIDs = [1 2 3 4];

    % 极限状态函数
    Prob.Fung = @(x) NuMAD_Fung_strength_prob(x, workDir, compIDs);

    % 初始点
    Prob.X0 = Prob.mu;

    Prob = ParaStat(Prob,'StoP');
end

end
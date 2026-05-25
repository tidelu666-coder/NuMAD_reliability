function Prob = ParaStat(Prob,Flag)
% Transformation between distribution parameters and statistical parameters of variables
% Flag: 'StoP','PtoS'
% 

Nx = Prob.Nx;
Dist = Prob.Dist;
if strcmp(Flag,'StoP')
    if  isfield(Prob,'mu') & isfield(Prob,'sd')
        mu = Prob.mu ;  sd = Prob.sd;
        for i=1:Nx
            mux = mu(i); sdx = sd(i); 
            if strcmp(Dist{i}, 'unif')      Para{i} = [mux-sqrt(3)*sdx  mux+sqrt(3)*sdx]; 
            elseif strcmp(Dist{i}, 'exp')   Para{i} = [mux ];  
            elseif strcmp(Dist{i}, 'norm')  Para{i} = [mux  sdx ]; 
            elseif strcmp(Dist{i}, 'logn')  Para{i} = [log(mux)-1/2*log(1+(sdx/mux)^2)   sqrt(log((sdx/mux)^2+1)) ]; % 
            elseif strcmp(Dist{i}, 'rayl')  Para{i} = [mux/sqrt(pi/2) ]; 
            elseif strcmp(Dist{i}, 'gam')   Para{i}= [(mux/sdx)^2 sdx^2/mux]; % ×¢Òâ²ÎÊýË³Ðò
            elseif strcmp(Dist{i}, 'ev')    Para{i} = [mux+0.577215*sqrt(6)*sdx/pi   sqrt(6)*sdx/pi];  
            else error('the distribution is not include in the ParaDist !');
            end
        end
        Prob.Para = Para;
    else
        fprintf('Error: There are no mu or sd!');
    end

elseif strcmp(Flag,'PtoS')
    if isfield(Prob,'Para')
        Para = Prob.Para ;
        mu = zeros(1,Nx); sd = zeros(1,Nx);
        for i=1:Nx
            ab = Para{i};  % ab: [p1 p2]
            if strcmp(Dist{i}, 'unif'),  [mu(i) sd(i)] = unifstat(ab(1),ab(2)); 
            elseif strcmp(Dist{i}, 'exp'),   [mu(i) sd(i)] = expstat(ab(1)); 
            elseif strcmp(Dist{i}, 'norm'),  [mu(i) sd(i)] = normstat(ab(1),ab(2));
            elseif strcmp(Dist{i}, 'logn'),  [mu(i) sd(i)] = lognstat(ab(1),ab(2)); 
            elseif strcmp(Dist{i}, 'wbl'),   [mu(i) sd(i)] = wblstat(ab(1),ab(2));
            elseif strcmp(Dist{i}, 'rayl'),  [mu(i) sd(i)] = raylstat(ab(1));
            elseif strcmp(Dist{i}, 'gam'),   [mu(i) sd(i)] = gamstat(ab(1),ab(2));
            elseif strcmp(Dist{i}, 'ev'),    [mu(i) sd(i)] = evstat(ab(1),ab(2)); 
            else  error('the distribution is not include in the StatDist !')
            end 
        end
        sd=sqrt(sd);
        Prob.mu = mu ; 
        Prob.sd = sd ;
    else
        fprintf('Error: There are no Para !');
    end
else
    fprintf('Error: No trans of Para&Stat has take place.')
end
    

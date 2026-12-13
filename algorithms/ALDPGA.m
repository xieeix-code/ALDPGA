function [Fbest,Xbest,CNVG]=ALDPGA(N,T,lb,ub,dim,fobj)
% ALDPGA  Enhanced Plant Growth Algorithm with Adam learning, Levy flight,
%         and dynamic stage control.
%
%   [Fbest, Xbest, CNVG] = ALDPGA(N, T, lb, ub, dim, fobj) minimizes the
%   black-box objective function fobj over the box domain [lb, ub].
%
%   Inputs:
%     N     - Population size (positive integer).
%     T     - Maximum number of iterations (positive integer).
%     lb    - Lower bound: scalar or 1-by-dim row vector.
%     ub    - Upper bound: scalar or 1-by-dim row vector.
%     dim   - Problem dimensionality (positive integer).
%     fobj  - Objective function handle accepting a 1-by-dim row vector and
%             returning a scalar fitness value to minimize.
%
%   Outputs:
%     Fbest - Best objective value found.
%     Xbest - Best decision vector found (1-by-dim row vector).
%     CNVG  - Best-so-far convergence curve across iterations (1-by-T).
%
%   Dependencies:
%     - initialization(N, dim, ub, lb) on the MATLAB path.
%     - Statistics and Machine Learning Toolbox (random('Normal', ...) in
%       the local levy helper).
%
%   Reference:
%     Y. Xie, W. Li, B. Qin, and S. Gao, "An Enhanced Plant Growth
%     Algorithm with Adam Learning, Levy Flight, and Dynamic Stage
%     Control," Symmetry, vol. 18, no. 1, art. 64, 2026.
%     DOI: 10.3390/sym18010064

vec_flag=[1,-1];
Nl=round((0.2*rand+0.4)*N);
Ns=N-Nl;
half_dim = ceil(dim/2); % Ensure odd dimensions complete all hopping steps

% Adam-inspired surrogate update parameters (Eqs. (7)-(8), (20)-(21))
beta1 = 0.9;
beta2 = 0.999;
epsilon = 1e-8; % Small constant for numerical stability
lr_max = 0.01; % Initial (maximum) learning rate
lr_min = 0.0005; % Final (minimum) learning rate

alpha1 = cos((1-rand(N,1))*2*pi); % Directional coefficient per cell (Eq. (15))
m = zeros(N, dim); % First-moment estimates for N individuals
v = zeros(N, dim); % Second-moment estimates for N individuals

% Standardize scalar bounds to 1-by-dim row vectors
if size(lb, 2) == 1
    lb = ones(1,dim).*lb;
    ub = ones(1,dim).*ub;
end

% Initialize population and evaluate initial fitness
X=initialization(N,dim,ub,lb);

fitness = zeros(1, N);
for i=1:N
    fitness(i)=feval(fobj,X(i,:));
end

[GYbest, gbest] = min(fitness);
Xbest= X(gbest,:);
Fbest=GYbest;
CNVG = zeros(1, T); % Best fitness at each iteration

% Dimension-adaptive Levy flight parameters
if dim <= 30
    beta = 1.5;
    scale = 0.8;
elseif dim <= 80
    beta = 1.7;
    scale = 1.2 / sqrt(dim);
else
    beta = 1.9;
    scale = 2.0 / sqrt(dim);
end

t=0;

while t<T
    lr = lr_max - (lr_max - lr_min) * (t / T); % Linearly decaying learning rate (Eq. (20))

    % Partition population into shaded (Xs) and light (Xl) regions
    Xs=X(1:Ns,:);
    Xl=X(Ns+1:N,:);
    fitness_s=fitness(1:Ns);
    fitness_l=fitness(Ns+1:N);

    [fitnessBest_s, gbest1] = min(fitness_s);
    Xbest_s = Xs(gbest1,:);

    [fitnessBest_l, gbest2] = min(fitness_l);
    Xbest_l = Xl(gbest2,:);

    t=t+1;

    % Simulated annealing temperature schedule for light region (Eq. (23))
    T0_light = 0.3; % Initial temperature
    Tf_light = 1e-5; % Final temperature
    T_light  = T0_light * (Tf_light / T0_light)^(t / T);
    alpha = exp(-0.5*t/T); % Decaying growth-limiting factor

    % Time-dependent oscillatory weight w (Eq. (15))
    w =abs(rand() * ((1 / T^2) * t^2 - 2 / T * t + 1 / 2));

    % Boundary clamping and re-evaluation for shaded region (standard PGA step)
    for i=1:size(Xs,1)
        FU=Xs(i,:)>ub; FL=Xs(i,:)<lb;
        Xs(i,:)=(Xs(i,:).*(~(FU+FL)))+ub.*FU+lb.*FL;
        fitness_s(i) = fobj(Xs(i,:));
        % Sync back to full population
        X(i,:) = Xs(i,:);
        fitness(i) = fitness_s(i);
        if fitness_s(i)<fitnessBest_s
            fitnessBest_s=fitness_s(i);
            Xbest_s=Xs(i,:);
        end
    end

    % Boundary clamping and re-evaluation for light region
    for i=1:size(Xl,1)
        FU=Xl(i,:)>ub; FL=Xl(i,:)<lb;
        Xl(i,:)=(Xl(i,:).*(~(FU+FL)))+ub.*FU+lb.*FL;
        fitness_l(i) = fobj(Xl(i,:));
        % Sync back to full population (offset by Ns)
        X(Ns+i, :) = Xl(i,:);
        fitness(Ns+i) = fitness_l(i);
        if fitness_l(i)<fitnessBest_l
            fitnessBest_l=fitness_l(i);
            Xbest_l=Xl(i,:);
        end
    end

    % Curvature factor (cf. Eq. (3); uses shaded-region mean and +epsilon as published)
    flag_index = floor(2*rand()+1); % Uniform index in {1, 2}
    beta_curvaure=vec_flag(flag_index); % Random direction sign in {-1, +1}
    Curvaure=beta_curvaure*(alpha-mean(fitness_s)/Fbest+ epsilon);

    %% Light region: dynamic switch between PGA mitosis and Adam-guided refinement
    % Sigmoid switching probability for gradient-like refinement in the light region
    k_phase   = 13; % k_phase controls steepness. The midpoint stays at 70% of the iteration budget.
    p_grad = @(t,T) 1./(1+exp(-k_phase*(t/T - 0.7)));

    prob_grad = p_grad(t, T);

    if rand < prob_grad
        % Adam-guided refinement with Metropolis acceptance (Algorithm 1)
        Xl_original_indices = Ns + 1 : N;

        for i=1:size(Xl,1)
            X_idx = Xl_original_indices(i); % Index in full population X

            npo_line = Xl(i,:); % Initial candidate search line

            for k = 1:half_dim
                % Construct candidate search line npo_line (Eq. (14))
                if k == 1 % First hopping step: momentum-like combination
                    npo_line = w .* Xl(i, :) + alpha1(i) .* Xl(i, :);
                else % Subsequent steps: periodic perturbation (damped frequency for dim >= 50)
                    if dim>=50
                        npo_line = Xl(i, :) + (sin(2 * pi * t /dim)) .* npo_line;
                    else
                        npo_line = Xl(i, :) + (sin(2 * pi * dim * t)) .* npo_line;
                    end
                end

                % Sample two distinct reference cells from the light region
                L = size(Xl, 1);
                idx_pool = randperm(L);
                idx_pool(idx_pool == i) = [];
                if numel(idx_pool) < 2
                    break; % Skip if fewer than two reference cells exist
                end
                a1 = idx_pool(1);
                a2 = idx_pool(2);

                % Relative fitness direction factor zeta (Eq. (17)) and mean offset P
                zeta = ((fitness_l(a1) - fitness_l(i)) / abs(fitness_l(a1) - fitness_l(i) + epsilon));
                po_mean = mean(Xl); % Light-region mean position
                P = (po_mean - npo_line); % Offset direction toward light-region mean

                % Adam-inspired surrogate guiding point (Eq. (21))
                [f, m(X_idx,:), v(X_idx,:)] = gtdt(Xbest, P, lr, t, beta1, beta2, epsilon, ...
                    m(X_idx,:), v(X_idx,:));

                % Candidate solutions 1 and 2 with linearly decaying random weights (Eq. (18))
                a_rand = (1 - t / T) * rand(1, dim);
                npo_1a = npo_line + zeta .* a_rand .* (f - Xl(a1, :)) - a_rand .* (npo_line - Xl(a2, :));
                npo_1b = Xl(a1, :) + a_rand .* (f - Xl(a2, :));

                % Smooth probability dimension-wise selection between candidates (Eq. (19))
                for j = 1:dim
                    if rand < 0.5 + 0.2*sin(2*pi*t/T)
                        npo_line(1, j) = npo_1b(1, j);
                    else
                        npo_line(1, j) = npo_1a(1, j);
                    end
                end

                % Boundary clamping
                npo_line = max(npo_line, lb);
                npo_line = min(npo_line, ub);

                % Evaluate fitness and apply Metropolis acceptance criterion (Eqs. (22), (24))
                newfit = fobj(npo_line);
                delta = newfit - fitness(X_idx);
                if (delta < 0) || (rand < exp(-delta / max(T_light, eps)))
                    % Update full population and light-region subpopulation
                    X(X_idx, :)     = npo_line;
                    fitness(X_idx)  = newfit;
                    Xl(i,:)         = npo_line;
                    fitness_l(i)    = newfit;
                    % Keep greedy update for the global best solution
                    if newfit < Fbest
                        Fbest = newfit;
                        Xbest = npo_line;
                    end
                end
            end
        end
    else
        % Original PGA mitosis and auxin redistribution in the light region (Eq. (1))
        Xl_original_indices = Ns + 1 : N; % Light-region indices in full population
        numL = size(Xl,1);
        Xlnew_all = zeros(numL*2, dim); % Two offspring per cell
        fitness_lNew_all = zeros(1, numL*2);
        new_idx = 1;

        for i = 1:numL
            r2 = 2 * rand(1,dim) - 1; % Uniform in [-1, 1]
            r3 = 2 * rand(1,dim) - 1;
            r4 = 2 * rand(1,dim) - 1;
            dd = randi([1,N]); % Random reference cell index
            beta = vec_flag(randi([1,2])); % Random direction sign in {-1, +1}

            % Mutation operator (Eq. (1))
            Xlnew1(1,:) = X(dd,:) ...
                + beta * alpha .* r2 .* abs(X(dd,:) - Xl(i,:)) ...
                + beta * alpha .* r3 .* abs(Xbest_l - Xl(i,:));

            % Auxin redistribution operator (Eq. (1))
            Xlnew1(2,:) = Xl(i,:) ...
                + alpha .* r4 .* abs(Xbest_l - Xl(i,:));

            % Boundary clamping and fitness evaluation
            for j = 1:2
                Tp = Xlnew1(j,:) > ub;
                Tm = Xlnew1(j,:) < lb;
                Xlnew1(j,:) = (Xlnew1(j,:).*(~(Tp+Tm))) + ub.*Tp + lb.*Tm;
                fitness_lNew(j) = fobj(Xlnew1(j,:));
            end

            % Store offspring in preallocated buffers
            Xlnew_all(new_idx:new_idx+1,:) = Xlnew1;
            fitness_lNew_all(new_idx:new_idx+1) = fitness_lNew;
            new_idx = new_idx + 2;
        end

        % Merge parent light region with offspring and keep top Nl cells
        Xl = [Xl; Xlnew_all];
        fitness_l = [fitness_l, fitness_lNew_all];
        [fitness_l, SortOrder] = sort(fitness_l);
        Xl = Xl(SortOrder,:);
        Xbest_l = Xl(1,:);
        fitnessBest_l = fitness_l(1);

        Xl = Xl(1:Nl,:);
        fitness_l = fitness_l(1:Nl);

        % Update global best
        if fitnessBest_l < Fbest
            Fbest = fitnessBest_l;
            Xbest = Xbest_l;
        end
    end

    %% Shaded region: global exploration with Adam-guided surrogate updates (Algorithm 2)
    for i = 1:size(Xs,1)
        X_idx = i; % Index in full population X
        npo_line = Xs(i,:);

        for k = 1:half_dim
            % Construct candidate search line for shaded region (Eq. (25))
            if k == 1
                npo_line = w .* Xs(i,:) + alpha1(i) .* Xs(i,:);
            else
                npo_line = Xs(i,:) + (sin(2 * pi * dim * t)) .* npo_line;
            end

            % Sample two distinct reference cells from the entire population
            idx_pool = randperm(N);
            idx_pool(idx_pool ==X_idx) = [];
            if numel(idx_pool) < 2, break; end
            a1 = idx_pool(1);
            a2 = idx_pool(2);

            % Relative fitness direction factor zeta and global-mean offset P (Eq. (26))
            zeta = (fitness(a1) - fitness(i)) / (abs(fitness(a1) - fitness(i)) + epsilon);

            mean_s = mean(X,1); % Full-population mean position
            P = mean_s - npo_line;

            % Adam-inspired surrogate guiding point (Eq. (27))
            [f_dir, m(i,:), v(i,:)] = gtdt(Xbest, P, lr, t, beta1, beta2, epsilon, ...
                m(i,:), v(i,:));

            % Linearly decaying random weight vector
            a_rand = (1 - t / T) * rand(1, dim);

            % Candidate solutions 1 and 2
            npo_1a = npo_line + zeta .* a_rand .* (f_dir - X(a1,:)) ...
                              - a_rand .* (npo_line - X(a2,:));
            npo_1b = X(a1,:) + a_rand .* (f_dir - X(a2,:));

            % Adaptive dimension-wise selection (Eq. (28))
            for j = 1:dim
                if rand / k > rand
                    npo_line(j) = npo_1b(j);
                else
                    npo_line(j) = npo_1a(j);
                end
            end

            % Boundary clamping and greedy acceptance (Eq. (29))
            npo_line = max(npo_line, lb);
            npo_line = min(npo_line, ub);

            newfit = fobj(npo_line);
            if newfit < fitness(X_idx)
                X(X_idx,:) = npo_line;
                fitness(X_idx) = newfit;
                Xs(i,:) = npo_line;
                fitness_s(i) = newfit;

                if newfit < Fbest
                    Fbest = newfit;
                    Xbest = npo_line;
                end
            end
        end
    end

    %% Subpopulation selection and synchronization
    % Sort and retain top Ns cells in shaded region
    [fitness_s, SortOrder]=sort(fitness_s);
    Xs=Xs(SortOrder,:);
    [fitnessBest_s,Sbest]=min(fitness_s);
    Xbest_s=Xs(Sbest,:);
    Xs=Xs(1:Ns,:);
    fitness_s=fitness_s(1:Ns);

    % Sort and retain top Nl cells in light region
    [fitness_l, SortOrder]=sort(fitness_l);
    Xl=Xl(SortOrder,:);
    [fitnessBest_l,lbest]=min(fitness_l);
    Xbest_l=Xl(lbest,:);
    Xl=Xl(1:Nl,:);
    fitness_l=fitness_l(1:Nl);

    % Reassemble full population and update global best
    X=[Xs;Xl];
    fitness=[fitness_s fitness_l];

    if fitnessBest_l<Fbest
        Fbest=fitnessBest_l;
        Xbest=Xbest_l;
    elseif fitnessBest_s<Fbest
        Fbest=fitnessBest_s;
        Xbest=Xbest_s;
    end

    %% Cell elongation and segmented Levy flight stage (Algorithm 3)
    p = 1 ./ (1 + exp(10 * (t / T - 0.5))); % Sigmoid switching probability (Eq. (30))
    if rand > p
        % Segmented Levy flight exploration (Eq. (33))
        tau = t/T;
        decay = (1-tau) ^0.7;
        Step = levy(N,dim,beta);
        span =(ub - lb );
        if tau > 0.4
            Xnew = X + scale * decay *  Step .* repmat(span,N,1);
        else
            Elite = repmat(Xbest, N, 1);
            Xnew  = X + scale * 0.8  * Step .* (Elite - X) .* rand(N, dim);
        end

        % Boundary clamping and greedy acceptance
        Xnew = max(Xnew, lb);
        Xnew = min(Xnew, ub);

        for i = 1:N
            newfit = fobj(Xnew(i,:));
            if newfit < fitness(i)
                X(i,:) = Xnew(i,:);
                fitness(i) = newfit;
                if newfit < Fbest
                    Fbest = newfit;
                    Xbest = Xnew(i,:);
                end
            end
        end
    else
        % Curvature-guided cell elongation (cf. Eqs. (4)-(6), vicinity weighted by 0.3)
        for i = 1:N
            r = 2*rand(1,dim)-1;
            beta = vec_flag(randi([1,2]));
            FOC = r .* (Curvaure .* (X(i,:) - Xbest));
            Cell_vicinity = beta * alpha .* r .* (X(i,:) + Xbest)/2;
            Xnew = X(i,:) + FOC + 0.3 * Cell_vicinity;
            Xnew = max(Xnew, lb);
            Xnew = min(Xnew, ub);

            newfit = fobj(Xnew);
            if newfit < fitness(i)
                X(i,:) = Xnew;
                fitness(i) = newfit;
                if newfit < Fbest
                    Fbest = newfit;
                    Xbest = Xnew;
                end
            end
        end
    end

    %% Periodic sorting, size guard, and region repartitioning
    if mod(t, 20) == 0 % Re-sort population and moment states every 20 iterations
        [fitness, SortOrder] = sort(fitness);
        X       = X(SortOrder,:);
        m       = m(SortOrder,:);
        v       = v(SortOrder,:);
        alpha1  = alpha1(SortOrder,:);
    end

    if fitness(1) < Fbest
        Fbest=fitness(1);
        Xbest=X(1,:);
    end

    % Guard against population overflow
    if size(X,1) > N
        X = X(1:N,:);
        fitness = fitness(1:N);
        m = m(1:N,:);
        v = v(1:N,:);
        alpha1 = alpha1(1:N,:);
    end

    % Repartition population into shaded and light regions for next iteration
    Nl=round((0.2*rand+0.4)*N);
    Ns=N-Nl;

    if Ns == 0
        Ns = 1;
        Nl = N - 1;
    end

    Xs=X(1:Ns,:);
    Xl=X(Ns+1:N,:);
    fitness_s=fitness(1:Ns);
    fitness_l=fitness(Ns+1:N);

    [fitnessBest_s, gbest1] = min(fitness_s);
    Xbest_s = Xs(gbest1,:);
    [fitnessBest_l, gbest2] = min(fitness_l);
    Xbest_l = Xl(gbest2,:);

    CNVG(t)=Fbest;
end
end

% =========================================================================
% Local Helper Functions
% =========================================================================

function [f, m_new, v_new] = gtdt(Xbest, P, lr, t, beta1, beta2, epsilon, m_old, v_old)
% GTDT  Compute Adam-inspired surrogate guiding point (Eqs. (7)-(8), (21), (27)).
%   Note: t must be >= 1 so bias-correction denominators remain nonzero.
    C = 1 - rand;
    grad = Xbest - C .* P; % Surrogate directional vector guided by Xbest

    % Update biased first- and second-moment estimates (Eq. (7))
    m_new = beta1 * m_old + (1 - beta1) * grad;
    v_new = beta2 * v_old + (1 - beta2) * (grad .^ 2);

    % Bias-corrected moment estimates (Eq. (8))
    m_hat = m_new / (1 - beta1 ^ t);
    v_hat = v_new / (1 - beta2 ^ t);

    % Guiding point update anchored at Xbest (Eqs. (21), (27))
    f = Xbest - lr * m_hat ./ (sqrt(v_hat) + epsilon);
end

function [z] = levy(n, m, beta)
% LEVY  Generate Levy flight step matrix using Mantegna's algorithm (Eqs. (11)-(12), (31)-(32)).
%   Requires Statistics and Machine Learning Toolbox for random('Normal', ...).
    if nargin < 3
        beta = 1.2;
    end

    num = gamma(1 + beta) * sin(pi * beta / 2);
    den = gamma((1 + beta) / 2) * beta * 2^((beta - 1) / 2);
    sigma_u = (num / den)^(1 / beta);

    u = random('Normal', 0, sigma_u, n, m);
    v = random('Normal', 0, 1, n, m);

    z = u ./ (abs(v).^(1 / beta));
end

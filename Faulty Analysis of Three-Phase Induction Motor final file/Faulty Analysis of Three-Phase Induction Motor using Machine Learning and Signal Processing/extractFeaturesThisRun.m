%% extractFeaturesThisRun.m
% Use AFTER running Simulink.
% Assumes:
%   - To Workspace blocks: Is_signal, Ir_signal, speed_signal, theta_signal, tout
%   - fixedCnnFilter.mat created by setupFixedCnn.m

%% 1) Make sure CNNs are loaded
if ~(exist('netScalar','var') && exist('netCurrents','var') && exist('windowLength','var'))
    if isfile('fixedCnnFilter.mat')
        load fixedCnnFilter.mat   % loads netScalar, netCurrents, windowLength, Fs, etc.
    else
        error('fixedCnnFilter.mat not found. Run setupFixedCnn.m first.');
    end
end

%% 2) Check that the Simulink variables exist
neededVars = {'Is_signal','Ir_signal','speed_signal','theta_signal','tout'};
for k = 1:numel(neededVars)
    if ~exist(neededVars{k},'var')
        error('Variable %s not found. Check To Workspace block names and rerun Simulink.', neededVars{k});
    end
end

%% 3) Extract raw signals
Is    = Is_signal;              % [N x 3] stator abc currents
Ir    = Ir_signal;              % [N x 3] rotor abc currents
omega = speed_signal(:,1);      % [N x 1] rotor speed (RPM)
theta = theta_signal(:,1);      % [N x 1] electrical angle (rad)
t     = tout;                   % [N x 1] time

%% 4) ONE-VECTOR FEATURES (use LAST window instead of first)
overlap = floor(windowLength/2);   % same as below in multi-window part

[FW_Is,    t_Is]    = cnnFeaturesOverWindows(Is,    t, netCurrents, windowLength, overlap);
[FW_Ir,    t_Ir]    = cnnFeaturesOverWindows(Ir,    t, netCurrents, windowLength, overlap);
[FW_speed, t_speed] = cnnFeaturesOverWindows(omega, t, netScalar,   windowLength, overlap);
[FW_theta, t_theta] = cnnFeaturesOverWindows(theta, t, netScalar,   windowLength, overlap);

feat_Is    = FW_Is(end,:);       % last window
feat_Ir    = FW_Ir(end,:);
feat_speed = FW_speed(end,:);
feat_theta = FW_theta(end,:);

features_all = struct( ...
    'Is_abc', feat_Is, ...
    'Ir_abc', feat_Ir, ...
    'Speed',  feat_speed, ...
    'Theta',  feat_theta);


signals = ["Is_abc"; "Ir_abc"; "Speed"; "Theta"];
F1 = [feat_Is(1);    feat_Ir(1);    feat_speed(1);    feat_theta(1)];
F2 = [feat_Is(2);    feat_Ir(2);    feat_speed(2);    feat_theta(2)];
F3 = [feat_Is(3);    feat_Ir(3);    feat_speed(3);    feat_theta(3)];
F4 = [feat_Is(4);    feat_Ir(4);    feat_speed(4);    feat_theta(4)];

T_global = table(signals, F1, F2, F3, F4, ...
    'VariableNames', {'Signal','Feat1','Feat2','Feat3','Feat4'});

disp('=== CNN features for full signal (one vector per signal) ===');
disp(T_global);

%% 5) MULTI-WINDOW FEATURES (feature matrices over time)
overlap = floor(windowLength/2);   % 50% overlap

[FW_Is,    t_Is]    = cnnFeaturesOverWindows(Is,    t, netCurrents, windowLength, overlap);
[FW_Ir,    t_Ir]    = cnnFeaturesOverWindows(Ir,    t, netCurrents, windowLength, overlap);
[FW_speed, t_speed] = cnnFeaturesOverWindows(omega, t, netScalar,   windowLength, overlap);
[FW_theta, t_theta] = cnnFeaturesOverWindows(theta, t, netScalar,   windowLength, overlap);

features_windows = struct( ...
    'Is_abc', struct('F', FW_Is,    'tCenter', t_Is), ...
    'Ir_abc', struct('F', FW_Ir,    'tCenter', t_Ir), ...
    'Speed',  struct('F', FW_speed, 'tCenter', t_speed), ...
    'Theta',  struct('F', FW_theta, 'tCenter', t_theta) );

disp('=== Multi-window CNN features computed ===');
disp(['Is_abc windows:    ', mat2str(size(FW_Is))]);
disp(['Ir_abc windows:    ', mat2str(size(FW_Ir))]);
disp(['Speed windows:     ', mat2str(size(FW_speed))]);
disp(['Theta windows:     ', mat2str(size(FW_theta))]);

%% 6) Save everything for later ML/training
save('features_lastRun.mat', 'features_all', 'T_global', 'features_windows');
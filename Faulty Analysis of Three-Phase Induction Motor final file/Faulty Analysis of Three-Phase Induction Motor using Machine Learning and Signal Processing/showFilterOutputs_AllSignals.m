%% showFilterOutputs_AllSignals.m
% Show time-domain outputs of each 1-D CNN filter
% for Is (phase A), Ir (phase A), speed and theta.
%
% Requirements (already set up in your project):
%   - Is_signal, Ir_signal, speed_signal, theta_signal in workspace
%   - setupFixedCnn.m has been run at least once
%   - fixedCnnFilter.mat exists (with h_lp, h_bp1, h_bp2, h_hp, Fs)

%% 1) Load filters and sampling frequency if needed
if ~(exist('h_lp','var') && exist('h_bp1','var') && ...
      exist('h_bp2','var') && exist('h_hp','var') && exist('Fs','var'))
    if isfile('fixedCnnFilter.mat')
        load('fixedCnnFilter.mat','h_lp','h_bp1','h_bp2','h_hp','Fs');
        disp('Loaded filters and Fs from fixedCnnFilter.mat');
    else
        error('Filters not found. Run setupFixedCnn.m first.');
    end
end

%% 2) Check signals exist
if ~exist('Is_signal','var')
    error('Is_signal not found in workspace. Log Is_abc to Is_signal first.');
end
if ~exist('Ir_signal','var')
    error('Ir_signal not found in workspace. Log Ir_abc to Ir_signal first.');
end
if ~exist('speed_signal','var')
    error('speed_signal not found in workspace. Log rotor speed first.');
end
if ~exist('theta_signal','var')
    error('theta_signal not found in workspace. Log electrical angle first.');
end

%% 3) Helper function to plot filter outputs for ONE signal
function plotFilterOutputs(x, Fs, h_lp, h_bp1, h_bp2, h_hp, signalName)

    x = x(:);                     % make sure column
    N = numel(x);
    t = (0:N-1)/Fs;               % time axis (s)

    % Convolution = same as CNN conv layer with these FIR kernels
    y_lp  = conv(x, h_lp,  'same');
    y_bp1 = conv(x, h_bp1, 'same');
    y_bp2 = conv(x, h_bp2, 'same');
    y_hp  = conv(x, h_hp,  'same');

    % Plot
    figure('Name',['1D-CNN filter outputs - ' signalName], ...
           'NumberTitle','off');

    subplot(5,1,1);
    plot(t, x); grid on;
    title(['Original signal: ', signalName]);
    ylabel('Signal');

    subplot(5,1,2);
    plot(t, y_lp); grid on;
    ylabel('LP out');

    subplot(5,1,3);
    plot(t, y_bp1); grid on;
    ylabel('BP1 out');

    subplot(5,1,4);
    plot(t, y_bp2); grid on;
    ylabel('BP2 out');

    subplot(5,1,5);
    plot(t, y_hp); grid on;
    ylabel('HP out');
    xlabel('Time (s)');
end

%% 4) Call helper for each of the four signals

% --- Stator currents: use phase-A (column 1) ---
plotFilterOutputs(Is_signal(:,1), Fs, h_lp, h_bp1, h_bp2, h_hp, ...
                  'Stator current Is_a');

% --- Rotor currents: phase-A (column 1) ---
plotFilterOutputs(Ir_signal(:,1), Fs, h_lp, h_bp1, h_bp2, h_hp, ...
                  'Rotor current Ir_a');

% --- Rotor speed (scalar) ---
plotFilterOutputs(speed_signal, Fs, h_lp, h_bp1, h_bp2, h_hp, ...
                  'Rotor speed');

% --- Electrical angle theta (scalar) ---
plotFilterOutputs(theta_signal, Fs, h_lp, h_bp1, h_bp2, h_hp, ...
                  'Electrical angle \theta');
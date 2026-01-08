%% setupFixedCnn.m
% Run this ONCE (after you have run Simulink at least once to get 'tout').

%% === 1) Get sampling frequency from Simulink time vector ===
Ttotal = tout(end) - tout(1);          % total simulated time (s)
Ntime  = numel(tout);                  % number of time samples

Fs = (Ntime - 1) / Ttotal;             % average sampling frequency

fprintf('Total time = %.4f s, N = %d, Fs ≈ %.2f Hz\n', ...
        Ttotal, Ntime, Fs);

% === 2) Design FIR filters for the CNNs ===
fFund = 50;                     % supply frequency (Hz) – change to 60 if needed

filterOrder = 64;               % EVEN order
L           = filterOrder + 1;  % filter length (65 taps)

% Normalized cutoff frequencies (0..1 = 0..Fs/2)
Wn_lp  = 2*fFund/Fs;                 % low-pass up to fundamental
Wn_bp1 = [0.8 1.2]*fFund*2/Fs;       % band around fundamental
Wn_bp2 = [1.5 3.0]*fFund*2/Fs;       % example higher band
Wn_hp  = 2*fFund/Fs;                 % high-pass above fundamental

h_lp  = fir1(filterOrder, Wn_lp,  'low');
h_bp1 = fir1(filterOrder, Wn_bp1, 'bandpass');
h_bp2 = fir1(filterOrder, Wn_bp2, 'bandpass');
h_hp  = fir1(filterOrder, Wn_hp,  'high');

numFilters = 4;

%% === 3) 1-CHANNEL CNN (for speed, theta, any scalar signal) ===
numChannels_scalar = 1;

W1 = zeros(L, numChannels_scalar, numFilters);
W1(:,1,1) = h_lp(:);
W1(:,1,2) = h_bp1(:);
W1(:,1,3) = h_bp2(:);
W1(:,1,4) = h_hp(:);
b1 = zeros(1, numFilters);

convLayer1 = convolution1dLayer(L, numFilters, ...
    "Padding","same", "Name","fixedConvScalar");
convLayer1.Weights = W1;
convLayer1.Bias    = b1;

layers_scalar = [
    sequenceInputLayer(numChannels_scalar,"Name","inputScalar")
    convLayer1
    reluLayer("Name","reluScalar")
    globalAveragePooling1dLayer("Name","gap")   % <-- unified name
    regressionLayer("Name","outputScalar")
];

netScalar = assembleNetwork(layers_scalar);

%% === 4) 3-CHANNEL CNN (for 3-phase stator/rotor currents) ===
numChannels_curr = 3;

W3 = zeros(L, numChannels_curr, numFilters);
for c = 1:numChannels_curr
    W3(:,c,1) = h_lp(:);
    W3(:,c,2) = h_bp1(:);
    W3(:,c,3) = h_bp2(:);
    W3(:,c,4) = h_hp(:);
end
b3 = zeros(1, numFilters);

convLayer3 = convolution1dLayer(L, numFilters, ...
    "Padding","same", "Name","fixedConvCurr");
convLayer3.Weights = W3;
convLayer3.Bias    = b3;

layers_curr = [
    sequenceInputLayer(numChannels_curr,"Name","inputCurrents")
    convLayer3
    reluLayer("Name","reluCurrents")
    globalAveragePooling1dLayer("Name","gap")   % <-- SAME name 'gap'
    regressionLayer("Name","outputCurrents")
];

netCurrents = assembleNetwork(layers_curr);

%% === 5) Choose window length for all signals ===
Twindow = 0.5;   % seconds of data per CNN window (you choose)

if Twindow > Ttotal
    error('Twindow (%.3f s) is longer than simulation time (%.3f s). Reduce Twindow or increase Stop Time.', ...
          Twindow, Ttotal);
end

windowLength = round(Twindow * Fs);

fprintf('Window length set to %d samples (%.4f s)\n', ...
        windowLength, windowLength/Fs);

%% === 6) Save everything so you can load it later ===
save fixedCnnFilter.mat netScalar netCurrents windowLength Fs ...
     h_lp h_bp1 h_bp2 h_hp;

disp('Fixed 1-D CNNs saved to fixedCnnFilter.mat (scalar + 3-phase currents).');
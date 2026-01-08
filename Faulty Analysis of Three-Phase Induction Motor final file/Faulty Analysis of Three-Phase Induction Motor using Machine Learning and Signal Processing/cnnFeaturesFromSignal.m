function feat = cnnFeaturesFromSignal(signal, netFixed, windowLength)
% cnnFeaturesFromSignal  Extract 1D-CNN features from any motor signal
%
%   feat = cnnFeaturesFromSignal(signal, netFixed, windowLength)
%   signal       : [N x C] time series from Simulink
%                  N = samples, C = channels (1 for scalar, 3 for 3-phase)
%   netFixed     : the fixed 1D CNN (1-channel or 3-channel)
%   windowLength : number of samples to use (e.g. 2048)
%
%   feat         : 1 x numFilters feature vector

   if nargin < 3
    windowLength = size(signal,1);   % use the whole signal by default
end

    N = size(signal,1);
    if N < windowLength
        error('Signal shorter than windowLength.');
    end

    % Take first windowLength samples for ALL channels
    x = signal(1:windowLength, :);   % [windowLength x C]

    % Make it [C x windowLength] as expected by sequenceInputLayer
    x = x.';                         % [C x windowLength]

    % CNN expects cell array of sequences
    Xcell = {x};

    % Get features from 'gap' layer (not the final regression output)
    feat = activations(netFixed, Xcell, "gap", "OutputAs","rows");
end
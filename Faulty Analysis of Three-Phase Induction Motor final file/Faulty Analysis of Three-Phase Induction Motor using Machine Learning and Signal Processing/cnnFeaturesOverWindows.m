function [F, tCenters] = cnnFeaturesOverWindows(signal, t, net, windowLength, overlap)
% cnnFeaturesOverWindows  Extract CNN features on sliding windows.
%
%   [F, tCenters] = cnnFeaturesOverWindows(signal, t, net, windowLength, overlap)
%
%   signal      : [N x C] time series (N samples, C channels)
%                 e.g. Is_signal (N x 3), Ir_signal (N x 3), speed_signal (N x 1)
%   t           : [N x 1] time vector (e.g. tout)
%   net         : fixed 1D-CNN (netCurrents for 3-phase, netScalar for 1-phase)
%   windowLength: samples per window (e.g. 2048)
%   overlap     : samples of overlap between windows (e.g. 1024 for 50%)
%
%   F           : [numWindows x numFilters] features
%   tCenters    : [numWindows x 1] time at the center of each window

    if nargin < 5
        overlap = floor(windowLength/2);   % default 50% overlap
    end

    N = size(signal,1);
    if N < windowLength
        error('Signal shorter than windowLength.');
    end

    step = windowLength - overlap;
    if step <= 0
        error('Overlap must be smaller than windowLength.');
    end

    numWin = floor((N - windowLength)/step) + 1;

    % Use the first window to determine number of filters
    firstSeg   = signal(1:windowLength, :);
    firstFeat  = cnnFeaturesFromSignal(firstSeg, net, windowLength);
    numFilters = numel(firstFeat);

    F        = zeros(numWin, numFilters);
    tCenters = zeros(numWin, 1);

    % Store first window result
    F(1,:)        = firstFeat;
    tCenters(1)   = mean(t(1:windowLength));

    % Remaining windows
    for k = 2:numWin
        idxStart = 1 + (k-1)*step;
        idxEnd   = idxStart + windowLength - 1;

        seg = signal(idxStart:idxEnd, :);          % [windowLength x C]
        F(k,:)      = cnnFeaturesFromSignal(seg, net, windowLength);
        tCenters(k) = mean(t(idxStart:idxEnd));
    end
end
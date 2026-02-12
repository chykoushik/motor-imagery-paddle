function feat = extract_features_window(win, fs)

   if nargin < 2 || isempty(fs)
        fs = 250;
    end

 
    chs = [2 4];   % EEG2 (C3-like), EEG4 (C4-like)

    % Frequency bands
    muBand   = [8 12];
    betaBand = [13 30];

    feat = zeros(1, 2*numel(chs));

    for k = 1:numel(chs)
        x = double(win(chs(k), :));

        % Remove DC 
        x = x - mean(x);

        % Welch PSD params
        n = numel(x);
        wlen = min(round(1.0 * fs), n);   % 1 second window
        if wlen < 32
            feat(:) = NaN;
            return;
        end
        nover = round(0.5 * wlen);
        nfft  = max(256, 2^nextpow2(wlen));

        [Pxx, F] = pwelch(x, wlen, nover, nfft, fs);

        muP   = bandpower_from_psd(Pxx, F, muBand);
        betaP = bandpower_from_psd(Pxx, F, betaBand);

        % Log bandpower for stability
        feat(1, (k-1)*2 + 1) = log(muP   + eps);
        feat(1, (k-1)*2 + 2) = log(betaP + eps);
    end
end

function bp = bandpower_from_psd(Pxx, F, band)
% Integrate PSD in [band(1), band(2)]
    idx = (F >= band(1)) & (F <= band(2));
    if ~any(idx)
        bp = 0;
        return;
    end
    bp = trapz(F(idx), Pxx(idx));
end

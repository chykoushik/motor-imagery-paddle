function bp = bandpower_from_psd(Pxx, F, band)
% band = [low high]
idx = (F >= band(1)) & (F <= band(2));
bp = trapz(F(idx), Pxx(idx));
end
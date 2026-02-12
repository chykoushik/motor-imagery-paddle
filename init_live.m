function state = init_live()


clc;

disp('Loading the library...');
lib = lsl_loadlib();

disp('Resolving an EEG-like LSL stream (robust)...');

result = {};
tStart = tic;
timeoutSec = 15;

while isempty(result)
    result = lsl_resolve_all(lib);
    pause(0.2);

    if toc(tStart) > timeoutSec
        error(['No LSL streams found after %d seconds.\n' ...
               'Check Unicorn LSL app is running and streaming.'], timeoutSec);
    end
end


bestInfo = [];
bestScore = -Inf;

for i = 1:length(result)
    info = result{i}; 

    nm = string(info.name());
    tp = string(info.type());
    fs = info.nominal_srate();
    ch = info.channel_count();

    % EEG-like constraints
    if ~(fs >= 200 && fs <= 300 && ch >= 8)
        continue;
    end

  
    score = 0;

    if contains(upper(tp), "EEG"), score = score + 5; end
    if contains(upper(nm), "EEG"), score = score + 5; end

    % Prefer closer to 250Hz
    score = score - abs(fs - 250) * 0.1;

    % Prefer 8ch slightly (pure EEG) but allow 17 etc.
    score = score - abs(ch - 8) * 0.05;

    if score > bestScore
        bestScore = score;
        bestInfo = info;
    end
end

if isempty(bestInfo)
    disp('--- Available LSL streams (debug) ---');
    for i = 1:length(result)
        info = result{i};
        fprintf('%d) name=%s | type=%s | ch=%d | fs=%.0f\n', ...
            i, info.name(), info.type(), info.channel_count(), info.nominal_srate());
    end
    error(['No suitable EEG-like stream found.\n' ...
           'Make sure Unicorn LSL is streaming EEG (or all signals) at ~250 Hz and >=8 channels.']);
end

fprintf('Selected stream: name=%s | type=%s | fs=%.0f Hz | channels=%d\n', ...
    bestInfo.name(), bestInfo.type(), bestInfo.nominal_srate(), bestInfo.channel_count());

disp('Opening an inlet...');
inlet = lsl_inlet(bestInfo);

% --- State struct ---
state = struct();
state.inlet = inlet;

state.fs = bestInfo.nominal_srate();
if isempty(state.fs) || state.fs <= 0
    state.fs = 250; % fallback
end

nCh = bestInfo.channel_count();
state.stream_channels = nCh;

% Channel selection policy
% If "all signals" => often 17ch. Usually first 8 are EEG.
if nCh >= 8
    state.use_channels = 1:8;
else
    state.use_channels = 1:nCh;
end
state.n_channels = numel(state.use_channels);

% Buffer convention: channels x samples
state.buffer = [];

[chunk, ~] = inlet.pull_chunk();
if ~isempty(chunk)
    % Ensure channels x samples
    if size(chunk,1) ~= nCh && size(chunk,2) == nCh
        chunk = chunk.';
    end

    if size(chunk,1) >= max(state.use_channels)
        state.buffer = chunk(state.use_channels, :);
    end
end

disp('init_live complete.');
fprintf('Using channels: %s (total=%d)\n', mat2str(state.use_channels), state.n_channels);

end
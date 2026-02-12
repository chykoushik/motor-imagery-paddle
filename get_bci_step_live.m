function [move_dir, state] = get_bci_step_live(state, centroid_left, centroid_right, mu, sig, winSec)

fs = state.fs;
winSamp = round(winSec * fs);
move_dir = 0;

% Pull + buffer 
[chunk, ~] = state.inlet.pull_chunk();

if ~isempty(chunk)
    nCh_stream = state.stream_channels;

    % Ensure chunk is channels x samples
    if size(chunk,1) ~= nCh_stream && size(chunk,2) == nCh_stream
        chunk = chunk.';
    end

    % Keep only EEG channels (typically 1:8) if configured
    if isfield(state,'use_channels')
        chunk = chunk(state.use_channels, :);
    end

    % Append to buffer
    if isempty(state.buffer)
        state.buffer = chunk;
    else
        if size(state.buffer,1) ~= size(chunk,1)
            % Reset buffer if stream shape changed
            state.buffer = chunk;
        else
            state.buffer = [state.buffer, chunk]; 
        end
    end
end

% Not enough data yet
if isempty(state.buffer) || size(state.buffer,2) < winSamp
    return;
end

% Latest window: channels x winSamp (expect 8 x winSamp)
X = state.buffer(:, end-winSamp+1:end);

% Feature extraction (EXACT training) 
feat = extract_features_window(X, fs);   % 1x4: [mu2 beta2 mu4 beta4]
if any(isnan(feat)) || numel(feat) ~= numel(mu)
    move_dir = 0;
    return;
end

% z-normalize (mu/sig are 1x4)
fz = (feat(:) - mu(:)) ./ (sig(:) + 1e-8);   % 4x1

% centroid distances (centroids should be 1x4)
cL = centroid_left(:);
cR = centroid_right(:);

dL = sum((fz - cL).^2);
dR = sum((fz - cR).^2);

diff = dR - dL;  % >0 => closer to LEFT centroid, <0 => closer to RIGHT centroid


if ~isfield(state,'bias_ready')
    state.bias_ready  = false;
    state.bias_buf    = [];
    state.bias        = 0;
    state.bias_target = 12;   % ~3 sec if called every 0.25 sec
end

if ~state.bias_ready
    state.bias_buf(end+1) = diff; 
    if numel(state.bias_buf) >= state.bias_target
        state.bias = median(state.bias_buf);
        state.bias_ready = true;
    end
    move_dir = 0;
else
    diff_corr = diff - state.bias;

    % deadzone (tune)
    deadzone = 0.02;   % imp when moving paddle via eeg 

    if abs(diff_corr) < deadzone
        move_dir = 0;
    elseif diff_corr > 0
        % diff>0 => LEFT class => paddle left
        move_dir = -1;
    else
        % diff<0 => RIGHT class => paddle right
        move_dir = +1;
    end
end


maxKeep = round(20 * fs);
if size(state.buffer,2) > maxKeep
    state.buffer = state.buffer(:, end-maxKeep+1:end);
end

end

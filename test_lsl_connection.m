clc;
clear;
close all;

disp('================================================');
disp('Testing LSL Connection to Unicorn Headset');
disp('================================================');
disp(' ');

%% Step 1: Load LSL library
disp('Step 1: Loading LSL library...');
lib = lsl_loadlib();
disp('LSL library loaded successfully');
disp(' ');

%% Step 2: Resolve EEG stream
disp('Step 2: Searching for EEG stream...');
disp('   (This may take a few seconds)');
result = {};
while isempty(result)
   
    result = lsl_resolve_all(lib);
    pause(0.2);
end
disp('LSL stream found!');
disp(' ');

%% Step 3: Create inlet and read stream info
disp('Step 3: Reading stream information...');
inlet = lsl_inlet(result{1});

info = inlet.info();
stream_name = info.name();
stream_type = info.type();
fs = info.nominal_srate();
nCh = info.channel_count();

fprintf('   Stream name: %s\n', stream_name);
fprintf('   Stream type: %s\n', stream_type);
fprintf('   Sampling rate: %.0f Hz\n', fs);
fprintf('   Number of channels: %d\n', nCh);
disp(' ');

%% Step 4: Pull test data
disp('Step 4: Pulling test data...');
disp('   (Collecting 2 seconds of data)');

duration_sec = 2;
t0 = tic;

all_data = [];   % samples x channels
all_ts   = [];   % samples x 1

while toc(t0) < duration_sec
    [chunk, ts] = inlet.pull_chunk();

    if isempty(chunk)
        pause(0.01);
        continue;
    end

    % Normalize orientation to samples x channels
    % Some LSL setups return channels x samples; we enforce samples x channels.
    if size(chunk,2) ~= nCh && size(chunk,1) == nCh
        chunk = chunk.'; % now N x nCh
    end

    % Sanity checks / fixes
    if size(chunk,2) ~= nCh
        warning('Unexpected chunk size %s (expected Nx%d). Skipping this chunk.', mat2str(size(chunk)), nCh);
        continue;
    end

    % Ensure ts is a column vector with one timestamp per sample
    if isempty(ts)
        % If timestamps missing, synthesize (rare)
        ts = nan(size(chunk,1),1);
    else
        ts = ts(:);
        if numel(ts) ~= size(chunk,1)
            % If mismatch, try to repair by truncation to common length
            m = min(numel(ts), size(chunk,1));
            chunk = chunk(1:m, :);
            ts = ts(1:m);
        end
    end

    % Append (vertcat: samples accumulate down)
    all_data = [all_data; chunk];
    all_ts   = [all_ts; ts];

    pause(0.005);
end

%% Report
if isempty(all_data)
    disp('No data received. Check Unicorn connection / LSL stream.');
else
    fprintf('Received %d samples (%0.2f sec)\n', size(all_data,1), size(all_data,1)/fs);
    fprintf('   Data matrix size: %s (samples x channels)\n', mat2str(size(all_data)));

    % Quick plot of channel 1
    figure('Name','Unicorn LSL Test');
    plot(all_data(:,1));
    xlabel('Sample');
    ylabel('Amplitude');
    title('Channel 1 (first 2 seconds)');
    grid on;
end

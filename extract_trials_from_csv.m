function [X, y] = extract_trials_from_csv(csvFile, fs)

    if nargin < 2 || isempty(fs)
        fs = 250;
    end

  
    % Read CSV
 
    T = readtable(csvFile, 'VariableNamingRule', 'preserve');
    T.Properties.VariableNames = strtrim(T.Properties.VariableNames);

   
    eeg = table2array(T(:, 1:8))';  % 8 x N

    % TRIG: accept 'TRIG' or ' TRIG'
    if any(strcmp(T.Properties.VariableNames, 'TRIG'))
        trig = T.TRIG;
    elseif any(strcmp(T.Properties.VariableNames, ' TRIG'))
        trig = T.(' TRIG');
    else
        error('TRIG column not found. Expected TRIG or " TRIG".');
    end

    trig = double(trig(:));  % N x 1


    % Clean trigger values into {0,1,2}

    trig_clean = zeros(size(trig));
    trig_clean(trig >= 1.5) = 2;
    trig_clean(trig >= 0.5 & trig < 1.5) = 1;

    N = numel(trig_clean);


    change_pts = [1; find(diff(trig_clean) ~= 0) + 1; N + 1];
    starts = change_pts(1:end-1);
    ends   = change_pts(2:end) - 1;

    X = [];
    y = [];

    % minimum trial duration (to avoid tiny segments)
    minTrialSec = 1.0;
    minLen = round(minTrialSec * fs);

    for i = 1:numel(starts)
        s = starts(i);
        e = ends(i);

        lab = trig_clean(s); 

        % Ignore REST segments
        if lab == 0
            continue;
        end

        % Skip too short segments
        if (e - s + 1) < minLen
            continue;
        end

        win = eeg(:, s:e);         
        feat = extract_features_window(win, fs);

        if any(isnan(feat)) || isempty(feat)
            continue;
        end

        X = [X; feat];               
        y = [y; (lab == 2)];          
    end

    fprintf('Extracted %d trials (LEFT=%d, RIGHT=%d), nFeat=%d\n', ...
        size(X,1), sum(y==0), sum(y==1), size(X,2));
end

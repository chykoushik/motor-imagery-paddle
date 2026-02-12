clear; clc; close all

load('model_pkg.mat');

centroid_left  = model_pkg.model.centroid_left;
centroid_right = model_pkg.model.centroid_right;
mu  = model_pkg.mu;
sig = model_pkg.sig;

winSec  = 1.0;     
stepSec = 0.25;    

deadzone   = 0;        
jumpMode   = true;     
printEvery = 1;       

TOTAL_ROUNDS  = 15;   
WARMUP_ROUNDS = 5;    
SCORED_ROUNDS = TOTAL_ROUNDS - WARMUP_ROUNDS;  

state = init_live();
fs = state.fs;

disp('---------------- LIVE STREAM INFO ----------------');
disp(state);
fprintf("fs=%d, stream_channels=%d, use_channels=%s\n", ...
    state.fs, state.stream_channels, mat2str(state.use_channels));
disp('--------------------------------------------------');


% Pre-buffer EEG

disp('Pre-buffering EEG (2 seconds)...');
t0 = tic;
while toc(t0) < 2.0
    [chunk,~] = state.inlet.pull_chunk();
    if ~isempty(chunk)
        nCh = state.stream_channels;

        % Ensure chunk is [channels x samples]
        if size(chunk,1) ~= nCh && size(chunk,2) == nCh
            chunk = chunk.';
        end

        % Keep only selected EEG channels
        chunk = chunk(state.use_channels, :);

        % Append into buffer
        if isempty(state.buffer)
            state.buffer = chunk;
        else
            state.buffer = [state.buffer, chunk];
        end

        % Cap buffer to prevent growth/jitter
        if size(state.buffer,2) > 5*fs
            state.buffer = state.buffer(:, end-5*fs+1:end);
        end
    end
    pause(0.02);
end
fprintf('Buffer size after prebuffer: %s\n', mat2str(size(state.buffer)));


% GAME WINDOW
WIDTH  = 800;
HEIGHT = 500;

fig = figure('Name','BCI Paddle Game (LIVE)','Color',[1 1 1]);
ax = axes(fig);
axis(ax,[0 WIDTH 0 HEIGHT]);
axis(ax,'manual'); axis(ax,'off'); hold(ax,'on');

LEFT_X  = WIDTH * 0.25;
MID_X   = WIDTH * 0.50;
RIGHT_X = WIDTH * 0.75;

PADDLE_Y = 30;
PADDLE_W = 120;
PADDLE_H = 20;

BALL_R = 12;
BALL_SPEED = 100;
BALL_START_Y = HEIGHT - 40;

pos2x = @(p) (p==-1)*LEFT_X + (p==0)*MID_X + (p==+1)*RIGHT_X;

% targets
targets = repmat(["L","R"],1,ceil(TOTAL_ROUNDS/2));
targets = targets(randperm(length(targets)));
targets = targets(1:TOTAL_ROUNDS);

% Scores
scoreTotal  = 0;  % hits across all 15 
scoreScored = 0;  % hits only in last 10 
scoredDone  = 0;  % number of scored rounds completed (max 10)

% Debug vars
stepCmd_last = 0;
updCount = 0;

for r = 1:TOTAL_ROUNDS

    isWarmup = (r <= WARMUP_ROUNDS);
    isScored = ~isWarmup;

    target = targets(r);
    targetPos = -1;
    if target == "R", targetPos = +1; end

    pPos = 0; % paddle lane: -1,0,+1
    ballX = LEFT_X; if target=="R", ballX = RIGHT_X; end
    ballY = BALL_START_Y;

    cla(ax);

    if isWarmup
        headerTxt = sprintf('Warm-up Round %d/%d\nTarget: %s\n\nGet Ready...', r, TOTAL_ROUNDS, target);
    else
        headerTxt = sprintf('Scored Round %d/%d (overall %d/%d)\nTarget: %s\n\nGet Ready...', ...
            (r-WARMUP_ROUNDS), SCORED_ROUNDS, r, TOTAL_ROUNDS, target);
    end

    text(ax, WIDTH/2, HEIGHT/2, headerTxt, ...
        'FontSize',20,'HorizontalAlignment','center','Color',[0 0 0]);
    drawnow;
    pause(2);

    tRound = tic;
    lastUpdate = -Inf;

    while ballY > PADDLE_Y && ishandle(fig)

        t = toc(tRound);

        % update command every stepSec
        if t - lastUpdate >= stepSec
            lastUpdate = t;
            updCount = updCount + 1;

            % BCI step 
          
            [stepCmd, state] = get_bci_step_live(state, centroid_left, centroid_right, mu, sig, winSec);

            if isempty(stepCmd) || ~isfinite(stepCmd)
                stepCmd = 0;
            end
            stepCmd_last = stepCmd;

        
            if jumpMode
            
                if stepCmd ~= 0
                    pPos = stepCmd;
                end
            else
              
                if stepCmd ~= 0
                    pPos = max(-1, min(+1, pPos + stepCmd));
                end
            end

            %  Console debug 
            if mod(updCount, printEvery) == 0
                fprintf("r=%d stepCmd=%+d | pPos=%+d\n", r, stepCmd, pPos);
            end
        end

        ballY = BALL_START_Y - BALL_SPEED * t;

        cla(ax);

        line(ax, [WIDTH/2 WIDTH/2], [0 HEIGHT], 'Color',[0.7 0.7 0.7], 'LineWidth',2);

        rectangle(ax,'Position',[ballX-BALL_R, ballY-BALL_R, 2*BALL_R, 2*BALL_R], ...
            'Curvature',[1 1],'FaceColor',[0 0 0],'EdgeColor','none');

        paddleX = pos2x(pPos);
        rectangle(ax,'Position',[paddleX-PADDLE_W/2, PADDLE_Y, PADDLE_W, PADDLE_H], ...
            'FaceColor',[0.2 0.5 0.9],'EdgeColor','none');

        paddleLabel = "M";
        if pPos==-1, paddleLabel="L"; end
        if pPos==+1, paddleLabel="R"; end

        % Header line
        if isWarmup
            topLine = sprintf("Warm-up %d/%d | Target: %s | Paddle: %s | TotalHits: %d", ...
                r, WARMUP_ROUNDS, target, paddleLabel, scoreTotal);
        else
            topLine = sprintf("Scored %d/%d | Target: %s | Paddle: %s | ScoredHits: %d/%d", ...
                (r-WARMUP_ROUNDS), SCORED_ROUNDS, target, paddleLabel, scoreScored, SCORED_ROUNDS);
        end

        text(ax, 20, HEIGHT-30, topLine, 'FontSize',12,'Color',[0 0 0]);

        % Show stepCmd on screen (more meaningful than "rawCmd" now)
        text(ax, 20, HEIGHT-55, sprintf("stepCmd=%+d | mode=%s", ...
            stepCmd_last, string(jumpMode)), ...
            'FontSize',11,'Color',[0 0 0]);

        text(ax, WIDTH-100, HEIGHT-30, ' LIVE', 'FontSize',12,'Color',[0.8 0 0], 'FontWeight','bold');

        drawnow;
        pause(0.01);
    end

    if ~ishandle(fig), break; end

    % Evaluate hit/miss 
    hit = (pPos == targetPos);

    if hit
        scoreTotal = scoreTotal + 1;
        if isScored
            scoreScored = scoreScored + 1;
        end
    end

    if isScored
        scoredDone = scoredDone + 1;
    end

    cla(ax);
    if hit
        msg = ' HIT!';
        col = [0 0.6 0];
    else
        msg = ' MISS';
        col = [0.8 0 0];
    end

    if isWarmup
        sub = sprintf("Warm-up round (not counted)\nTotalHits so far: %d", scoreTotal);
    else
        sub = sprintf("Scored round %d/%d\nScoredHits: %d/%d", scoredDone, SCORED_ROUNDS, scoreScored, SCORED_ROUNDS);
    end

    text(ax, WIDTH/2, HEIGHT/2, msg, 'FontSize',30, 'HorizontalAlignment','center', 'Color',col);
    text(ax, WIDTH/2, HEIGHT/2 - 60, sub, 'FontSize',14, 'HorizontalAlignment','center', 'Color',[0 0 0]);
    drawnow; pause(0.8);

end

if ishandle(fig)
    cla(ax);

    acc_scored = 100 * (scoreScored / max(1, SCORED_ROUNDS));
    acc_total  = 100 * (scoreTotal  / max(1, TOTAL_ROUNDS));

    text(ax, WIDTH/2, HEIGHT/2, ...
        sprintf(['Game Over!\n\n' ...
                 'Scored (last %d rounds): %d/%d  | Accuracy: %.1f%%\n' ...
                 'All rounds (incl. warm-up): %d/%d | Accuracy: %.1f%%'], ...
                SCORED_ROUNDS, scoreScored, SCORED_ROUNDS, acc_scored, ...
                scoreTotal, TOTAL_ROUNDS, acc_total), ...
        'FontSize',20,'HorizontalAlignment','center','Color',[0 0 0]);
    drawnow;
end
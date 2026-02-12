%% Step 1: Add LSL Library to Path
disp(' ');
disp('Step 1: Adding LSL library to MATLAB path...');

lsl_path = 'C:\Users\Koush\Desktop\BCI_Data\matlab\liblsl-Matlab-master\liblsl-Matlab-master';

if exist(lsl_path, 'dir')
    addpath(lsl_path);
    disp(['Added: ' lsl_path]);
    
    % Save path for future MATLAB sessions
    try
        savepath;
        disp('Path saved for future sessions');
    catch
        warning('Could not save path. You may need to run as administrator or add manually.');
    end
else
    error(['LSL path not found: ' lsl_path]);
end

%% Step 2: Verify LSL Installation
disp(' ');
disp('Step 2: Verifying LSL installation...');

if exist('lsl_loadlib', 'file')
    disp('lsl_loadlib found');
    
    % Try loading the library
    try
        lib = lsl_loadlib();
        disp('LSL library loaded successfully');
    catch ME
        disp('Error loading LSL library:');
        disp(['   ' ME.message]);
        return;
    end
else
    error('lsl_loadlib not found. Check LSL installation.');
end

%% Step 3: Check for Required Files
disp(' ');
disp('Step 3: Checking for required game files...');

required_files = {
    'BCI_Paddle_Game_Live.m'
    'init_live.m'
    'get_bci_step_live.m'
    'test_lsl_connection.m'
    'extract_features_window.m'
    'model_pkg.mat'
};

all_present = true;
for i = 1:length(required_files)
    if exist(required_files{i}, 'file')
        fprintf('   %s\n', required_files{i});
    else
        fprintf('   %s - MISSING!\n', required_files{i});
        all_present = false;
    end
end

if ~all_present
    disp(' ');
    disp('  Some files are missing.');
end

%% Step 4: Display Current Directory
disp(' ');
disp('Step 4: Current working directory:');
disp(['   ' pwd]);
disp(' ');
disp('Make sure all game files are in this directory.');

%% Step 5: Quick LSL Connection Test (Optional)
disp(' ');
disp('Step 5: Testing LSL connection (optional)...');
response = input('Do you want to test LSL connection now? (y/n): ', 's');

if strcmpi(response, 'y')
    disp(' ');
    disp('Searching for LSL stream...');
    disp('(Make sure Unicorn Suite is streaming)');
    
    result = lsl_resolve_byprop(lib, 'type', 'EEG', 1, 5.0);
    
    if isempty(result)
        disp(' No LSL stream found');
        disp(' ');
        disp('Troubleshooting:');
        disp('1. Open Unicorn Suite');
        disp('2. Connect to your device (Open button)');
        disp('3. Go to LSL Settings');
        disp('4. Click Start to begin streaming');
    else
        disp(' LSL stream found!');
        
        % Get stream info
        inlet = lsl_inlet(result{1});
        info = inlet.info();
        
        disp(['   Stream name: ' info.name()]);
        disp(['   Sampling rate: ' num2str(info.nominal_srate()) ' Hz']);
        disp(['   Channels: ' num2str(info.channel_count())]);
    end
end

%% Summary
disp(' ');
disp('================================================');
disp('SETUP COMPLETE');
disp('================================================');
disp(' ');
disp('Next Steps:');
disp('1. Make sure Unicorn Suite is running and streaming');
disp('2. Run: test_lsl_connection.m (to verify everything works)');
disp('3. Run: BCI_Paddle_Game_Live.m (to play the game!)');
disp(' ');
disp('For detailed instructions, see: SETUP_INSTRUCTIONS.md');
disp('For quick reference, see: QUICK_START_CHECKLIST.md');
disp('If you have issues, see: TROUBLESHOOTING.md');
disp('================================================');

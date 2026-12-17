%% Preprocessing data
% -Detects bad channels
% -Interpolates bad channels
% -Computes average ref
% -Computes ICA
% -Cleans data by removing IC not tagged as brain

close all;
clear all;
clc;

% Declare paths
[ret, Computer] = system('hostname');
if strfind(Computer, '2') == 22
    addpath('/Users/claraziane/Documents/MATLAB/eeglab2021.1/')
    addpath('/Users/claraziane/Documents/MATLAB/bemobil-pipeline');    % Bemobil pipeline
    addpath('/Users/claraziane/Documents/MATLAB/bemobil-pipeline/EEG_preprocessing')
    addpath('/Users/claraziane/Documents/MATLAB/bemobil-pipeline/AMICA_processing')
    addpath('/Users/claraziane/Documents//MATLAB/zapline-plus-main')
else
    addpath('/Users/claraziane/Documents/Académique/Informatique/MATLAB/eeglab2021.1')  % EEGLab
    addpath('/Users/claraziane/Documents/Académique/Informatique/bemobil-pipeline');    % Bemobil pipeline
    addpath('/Users/claraziane/Documents/Académique/Informatique/bemobil-pipeline/EEG_preprocessing')
    addpath('/Users/claraziane/Documents/Académique/Informatique/bemobil-pipeline/AMICA_processing')
    addpath('/Users/claraziane/Documents/Académique/Informatique/MATLAB/zapline-plus-main')
end
pathImport = '/Users/claraziane/Library/CloudStorage/OneDrive-UniversitedeMontreal/Projets/VRTIME/DATA/Processed/';


Participants = {'Thomas'}; 
Sessions     = {'Cave'; 'VR'}; 
Conditions   = {'TH_Rest_Cave';  'TH_Gait_Cave';  'TH_Rest_VR'};

extRoot  = '.set';

[ALLEEG EEG CURRENTSET ALLCOM] = eeglab;
VRTIME_bemobil_config
for iParticipant = 1:length(Participants)

    for iSession = 1%length(Sessions)

        pathRoot   = fullfile(pathImport, Participants{iParticipant}, Sessions{iSession}, '/EEG');

        if exist([pathRoot '/chanReject.mat']) == 2
            load([pathRoot '/chanReject.mat'])
        end

        for iCondition = 1:2%length(Conditions)
            path2save = [pathImport '03_Preprocessing' filesep  Participants{iParticipant} filesep Sessions{iSession} filesep  Conditions{iCondition}];           

            % Load
            fileRead = [Conditions{iCondition} extRoot];
            EEG = pop_loadset('filename', fileRead,'filepath', pathRoot);
            [ALLEEG EEG CURRENTSET] = pop_newset(ALLEEG, EEG, 1,'gui','on');

            % Remove line noise
            [ALLEEG EEG CURRENTSET] = bemobil_process_EEG_basics(ALLEEG, EEG, CURRENTSET,  [], {'x_dir' 'y_dir' 'z_dir'}, [], [], 'preprocessed.set', path2save , [], [], bemobil_config.zaplineConfig);

            %% Identify bad channels
            [chans_to_interp, chan_detected_fraction_threshold, detected_bad_channels, rejected_chan_plot_handle, detection_plot_handle] = ...
                bemobil_detect_bad_channels(EEG, ALLEEG, CURRENTSET, .95); %, chan2remove

            if length(chans_to_interp) > EEG.nbchan/5
                warndlg(['In subject ' Participants{iParticipant} ', ' num2str(length(chans_to_interp)) ' of ' num2str(EEG.nbchan)...
                    ' channels were rejected, which is more than 1/5th!'])
            end

            EEG.etc.channel_rejection.detection_threshold = chan_detected_fraction_threshold;
            EEG.etc.channel_rejection.bad_channel_detection = detected_bad_channels;

            %% Interpolation of bad channels and average reference
            [ALLEEG, EEG, CURRENTSET] = bemobil_interp_avref(EEG , ALLEEG, CURRENTSET, chans_to_interp, 'preprocessed.set', path2save);
            
            if isempty(chans_to_interp)
                chans_to_interp = NaN;
            end
            chanReject.([Conditions{iCondition}]) = chans_to_interp;
            save([pathRoot '/chanReject.mat'], 'chanReject');

            ALLEEG = []; EEG = [];
            clear chans_to_interp detected_bad_channels detection_plot_handle plotset rejected_chan_plot_handle chan2remove

        end %Conditions
        clear chans2interp chanReject

    end %Sessions
    
end %Participants
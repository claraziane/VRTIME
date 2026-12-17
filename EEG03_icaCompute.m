%% Preprocessing data
% -Computes ICA
% -Cleans data by removing IC tagged as eye
close all;
clear all;
clc;

% Declare paths
[ret, Computer] = system('hostname');
if strfind(Computer, '2') == 22
    pathImport = '/Users/claraziane/Library/CloudStorage/OneDrive-UniversitedeMontreal/Projets/VRTIME/DATA/Processed/';
    addpath('/Users/claraziane/Documents/MATLAB/eeglab2021.1')  % EEGLab
    addpath('/Users/claraziane/Documents/MATLAB/bemobil-pipeline');    % Bemobil pipeline
    addpath('/Users/claraziane/Documents/MATLAB/bemobil-pipeline/EEG_preprocessing')
    addpath('/Users/claraziane/Documents/MATLAB/bemobil-pipeline/AMICA_processing')
else
    pathImport = '/Users/claraziane/Library/CloudStorage/OneDrive-UniversitedeMontreal/Projets/VRTIME/DATA/Processed/';
    addpath('/Users/claraziane/Documents/Académique/Informatique/MATLAB/eeglab2021.1')  % EEGLab
    addpath('/Users/claraziane/Documents/Académique/Informatique/bemobil-pipeline');    % Bemobil pipeline
    addpath('/Users/claraziane/Documents/Académique/Informatique/bemobil-pipeline/EEG_preprocessing')
    addpath('/Users/claraziane/Documents/Académique/Informatique/bemobil-pipeline/AMICA_processing')

end

Participants = {'Thomas'}; 
Sessions     = {'Cave'; 'VR'}; 
Conditions   = {'TH_Rest_Cave';  'TH_Gait_Cave';  'TH_Rest_VR'};
fileName  = 'preprocessed.set';

[ALLEEG EEG CURRENTSET ALLCOM] = eeglab;
VRTIME_bemobil_config
for iParticipant = 1:length(Participants)

    for iSession = 1%length(Sessions)

        pathExport = [pathImport Participants{iParticipant} '/' Sessions{iSession} '/EEG'];
        if exist([pathExport '/icReject.mat']) == 2
            load([pathExport '/icReject.mat'])
        end

        for iCondition = 2%length(Conditions)
           
            condStr   = Conditions{iCondition};
            pathRoot  = fullfile(pathImport, '03_Preprocessing', Participants{iParticipant}, Sessions{iSession},Conditions{iCondition});

            % Load
            EEG = pop_loadset('filename', fileName,'filepath', pathRoot);
            [ALLEEG EEG CURRENTSET] = pop_newset(ALLEEG, EEG, 1,'gui','on');

            % Remove baseline of the signal (must be before filtering)
            EEG = pop_rmbase(EEG, [],[]);
            EEG = eeg_checkset(EEG);

            % ICA decomposition
            [ALLEEG, EEG, CURRENTSET] = bemobil_process_all_AMICA(ALLEEG, EEG, CURRENTSET, str2num(Participants{iParticipant}(end-3:end)), Sessions{iSession}, condStr, bemobil_config);

            icReject.([Conditions{iCondition}]) = EEG.etc.ic_cleaning.ICs_throw;
            save([pathExport '/icReject.mat'], 'icReject');

            ALLEEG = [];

        end
        clear icReject
        
    end
    
end
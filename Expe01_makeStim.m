clear;
close all
clc;

%% Make stimuli for task A

% Load forest audio file
[sndForest, Freq] = audioread('/Users/claraziane/Library/CloudStorage/OneDrive-UniversitedeMontreal/Projets/VRTIME/dataCollection/Audio/taskA/forest.wav');

duration = [2, 5, 9, 2, 5, 9, 6, 15, 27, 6, 15, 27];

A = 1;
startFrame = 1;
for iDuration = 1:length(duration)
    
    endFrame = startFrame+(Freq*duration(iDuration))-1;
    if ismember(iDuration, [4 10])
        A = A+1;
    end

    sndTemp = [];
    sndTemp = sndForest(startFrame:endFrame,:);

    % Save file
    audiowrite(['/Users/claraziane/Library/CloudStorage/OneDrive-UniversitedeMontreal/Projets/VRTIME/dataCollection/Audio/taskA/sndForest_A' num2str(A) '_' num2str(duration(iDuration)) 's.wav'], sndTemp, Freq);
    
    if iDuration == length(duration)-1
        startFrame = 240000;
    else
        startFrame = endFrame+1;
    end

end

%% Make stimuli for task B

% Make pure tones
[sndStim, Freq] = MakeBeep(600, 0.3);
[sndFeedback, ~]  = MakeBeep(1200, 0.3);

% Insert rise/fall time using hanning window
riseTime  = 0.012;
fallTime  = 0.404;

riseSamps = floor(Freq*riseTime);
fallSamps = floor(Freq*fallTime);

riseWin   = hann(riseSamps)';
fallWin   = hann(fallSamps)';

WinOn     = riseWin(1:ceil((length(riseWin))/2)); % rise
WinOff    = fallWin(ceil((length(fallWin))/2)+1:end); % fall
WinOn     = [WinOn ones(1,length(sndStim)-length(WinOn))];
WinOff    = [ones(1,length(sndStim)-length(WinOff)) WinOff];

% Pure tones with fall/rise time
sndStim     = sndStim.*WinOn.*WinOff;
sndFeedback = sndFeedback.*WinOn.*WinOff;

% Adding a 150ms delay to feedback sound
sndDelayed  = zeros(450*(Freq/1000),1);
sndDelayed(end-length(sndFeedback)+1:end) = sndFeedback;

% Create audio files for synchronization-continuation
sndSync = zeros(Freq,1);
sndSync(1:length(sndStim)) = sndStim;

% 30-30
sndSyncShort = repmat(sndSync,30,1);
sndSyncShort(end+1:end+length(sndSyncShort)) = 0;

% 60-60
sndSyncLong = repmat(sndSync,60,1);
sndSyncLong(end+1:end+length(sndSyncLong)) = 0;

% Convert to stereo
sndStim      = repmat(sndStim',1,2);
sndFeedback  = repmat(sndFeedback',1,2);
sndDelayed   = repmat(sndDelayed,1,2);
sndSyncShort = repmat(sndSyncShort,1,2);
sndSyncLong  = repmat(sndSyncLong,1,2);

% Save audio file of metronome
audiowrite('/Users/claraziane/Library/CloudStorage/OneDrive-UniversitedeMontreal/Projets/VRTIME/dataCollection/Audio/sndStim.wav', sndStim, Freq);
audiowrite('/Users/claraziane/Library/CloudStorage/OneDrive-UniversitedeMontreal/Projets/VRTIME/dataCollection/Audio/sndFeedback.wav', sndFeedback, Freq);
audiowrite('/Users/claraziane/Library/CloudStorage/OneDrive-UniversitedeMontreal/Projets/VRTIME/dataCollection/Audio/sndDelayed.wav', sndDelayed, Freq);
audiowrite('/Users/claraziane/Library/CloudStorage/OneDrive-UniversitedeMontreal/Projets/VRTIME/dataCollection/Audio/sndSyncShort.wav', sndSyncShort, Freq);
audiowrite('/Users/claraziane/Library/CloudStorage/OneDrive-UniversitedeMontreal/Projets/VRTIME/dataCollection/Audio/sndSyncLong.wav', sndSyncLong, Freq);

% % Play audio files
%sound(sndStim, Freq);
%sound(sndFeedback, Freq);


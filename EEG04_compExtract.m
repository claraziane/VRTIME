%% Extract entrained component
% 1. Sequence EEG in trials according to movement/beat onsets (-100:500 ms)
% 2. Compute covariance matrices S (from narrow-band filtered data) and R (from broadband signal)
% 3. Perform Generalized Eigen Decomposition (GED)
% 4. Extract entrained component

clear;
close all;
clc;
% Declare paths
[ret, Computer] = system('hostname');
if strfind(Computer, '2') == 22
    addpath('/Users/claraziane/Documents/MATLAB/eeglab2021.1')  % EEGLab
    addpath('/Users/claraziane/Documents/MATLAB/GED-master/'); %For Gaussian filtering
    addpath('/Users/claraziane/Documents/Repositories/tweetCodes/'); %Custom FIR check function
else
    addpath('/Users/claraziane/Documents/Académique/Informatique/MATLAB/eeglab2021.1'); %EEGLab
    addpath('/Users/claraziane/Documents/Académique/Informatique/Toolbox/GED-master/'); %For Gaussian filtering
    addpath('/Users/claraziane/Documents/Académique/Informatique/tweetCodes/'); %Custom FIR check function
end
pathEEG     = '/Users/claraziane/Library/CloudStorage/OneDrive-UniversitedeMontreal/Projets/VRTIME/DATA/Processed/05_Analysis/'; %Folder where preprocessed signals are (post ICA)
pathPreproc = '/Users/claraziane/Library/CloudStorage/OneDrive-UniversitedeMontreal/Projets/VRTIME/DATA/Processed/'; %Folders where movement/beat events are
pathResults = '/Users/claraziane/Library/CloudStorage/OneDrive-UniversitedeMontreal/Projets/VRTIME/Final/';  %Folder to save results

Participants = {'P'}; 
Sessions     = {'Cave'; 'VR'}; 
Conditions   = {'TH_Rest_Cave';  'TH_Gait_Cave';  'TH_Rest_VR'};

eeglab;
for iParticipant = 1:length(Participants)
    disp(Participants{iParticipant})

    for iSession = length(Sessions)

        for iCondition = length(Conditions)

            % Create folder for participant's results if does not exist
            pathParticipant = fullfile(pathResults, Participants{iParticipant}, '/', Sessions{iSession}, '/EEG/', Conditions{iCondition}, '/');
            if ~exist(pathParticipant, 'dir')
                mkdir(pathParticipant)
            end
       
            % Import EEG
            participantStr = Participants{iParticipant};
            pathImport = [pathEEG participantStr '/' Sessions{iSession} '/' Conditions{iCondition} '/'];
            fileRead   = [participantStr '_cleaned_with_ICA.set'];
           
            EEG = pop_loadset('filename', fileRead,'filepath', pathImport);
            [ALLEEG EEG CURRENTSET] = pop_newset(ALLEEG, EEG, 1,'gui','on');
            EEG = eeg_checkset(EEG);
            freqEEG = EEG.srate;
            chanLocs = EEG.chanlocs;

            % Electrode used for 'best-electrode' analyses
            electrode = 'Oz';
            elecLoc = chanLocs(strcmpi([{chanLocs.labels}], electrode) == 1);
            elecPos = strcmpi([{chanLocs.labels}], electrode);
            [~, elecPos] = max(elecPos);        

            data = [];
            data = double(EEG.data);
            dataTime = size(data,2);

            % Filter above 1 Hz
            [d,c] = butter(3, 1/(freqEEG/2), 'high') ; % High-pass filter parameters (>1 Hz)
            for iChan = 1:EEG.nbchan
                data(iChan,:) = filtfilt(d,c,data(iChan,:));
            end
            data = double(data);

            % Filter under 40 Hz
            [b,a] = butter(3, 40/(freqEEG/2), 'low') ; % Low-pass filter parameters (<40 Hz)
            for iChan = 1:EEG.nbchan
                data(iChan,:) = filtfilt(b,a,data(iChan,:));
            end
            data = double(data);
          
            % FFT Parameters
            fftRes   = ceil(freqEEG/.02); % FFT resolution of .02 Hz
            Hz       = linspace(0, freqEEG, fftRes);

            %% Compute covariance matrices

            dataFFT = [];
            dataFFT = abs(fft(data,fftRes,2)/(size(data,2)-1)).^2;

            % S covariance            
            % FIR-filter parameters
            firBand = [8 12];
            firOrder = round(12*(freqEEG/firBand(1)));
            firTrans = .15;
            [firW] = firCheck(firBand, firOrder, firTrans, freqEEG, 0);

            sData = [];
            for iElec = 1:size(data,1)
                sData(iElec,:) = filtfilt(firW,1,data(iElec,:));
            end
            
            epochTime = [freqEEG*5:freqEEG*5:size(data,2)];
            nEpoch = 1;
            for iEpoch = 1:length(epochTime)
                sTemp = sData(:,epochTime(iEpoch)-freqEEG*5+1:epochTime(iEpoch));
                sTemp = bsxfun(@minus,sTemp,mean(sTemp,2));
                sCovariance(:,:,nEpoch) = (sTemp*sTemp')/(size(sTemp,2)-1);

                rTemp = data(:,epochTime(iEpoch)-freqEEG*5+1:epochTime(iEpoch));
                rTemp = bsxfun(@minus,rTemp,mean(rTemp,2));
                rCovariance(:,:,nEpoch) = (rTemp*rTemp')/(size(rTemp,2)-1);

                nEpoch = nEpoch+1;
            end
            sCovMean = mean(sCovariance,3);
            rCovMean = mean(rCovariance,3);

            % Compute Euclidean distance
            sCovDistance = zeros(nEpoch-1,1);
            rCovDistance = zeros(nEpoch-1,1);

            for iEpoch = 1:nEpoch-1
                sCovTemp = squeeze(sCovariance(:,:,iEpoch));
                sCovDistance(iEpoch) = sqrt(sum((sCovTemp(:) - sCovMean(:)).^2));
     
                rCovTemp = squeeze(rCovariance(:,:,iEpoch));
                rCovDistance(iEpoch) = sqrt(sum((rCovTemp(:) - rCovMean(:)).^2));
            end

            % Convert distance to Z scores
            sCovZ = (sCovDistance-mean(sCovDistance)) / std(sCovDistance);
            rCovZ = (rCovDistance-mean(rCovDistance)) / std(rCovDistance);

            % Plot covariance distances
            figure, clf
            subplot(1,2,1); plot(sCovZ,'ks-','linew',2,'markerfacecolor','w','markersize',12);
            xlabel('Event'), ylabel('Z_{distance}'); title('Euclidean distance of S covariances from the mean')
            subplot(1,2,2); plot(rCovZ,'ks-','linew',2,'markerfacecolor','w','markersize',12);
            xlabel('Event'), ylabel('Z_{distance}'); title('Euclidean distance of R covariances from the mean')

            % Pick threshold to reject covariance matrice
            Threshold = 2.23; %probability of ~.013

            % Identify trials that exceed the threshold
            sCovReject = sCovZ > Threshold;
            rCovReject = rCovZ > Threshold;

            % Remove trials from covariance matrices and recompute grand average
            sCovariance(:,:,sCovReject) = [];
            sCovariance = mean(sCovariance,3);

            rCovariance(:,:,rCovReject) = [];
            rCovariance = mean(rCovariance,3);
            regulFactor = .01;
            rCovariance = (1-regulFactor)*rCovariance + regulFactor*mean(eig(rCovariance))*eye(size(rCovariance));

            % Plot covariance martices
            clim = [-1 1]*10;
            figure(3), clf
            subplot(121); imagesc(sCovariance);
            axis square; set(gca,'clim',clim); xlabel('Channels'), ylabel('Channels'); colorbar
            title('Covariance Matrix S');
            subplot(122); imagesc(rCovariance);
            axis square; set(gca,'clim',clim); xlabel('Channels'), ylabel('Channels'); colorbar
            title('Covariance Matrix R');
            saveas(figure(3), ['/' pathParticipant 'fig_ssepCovariance.png']);

            %% Extract component

            % Generalized eigendecomposition
            [W,Lambdas] = eig(sCovariance, rCovariance);
            [lambdaSorted, lambdaIndex] = sort(diag(Lambdas), 'descend'); 

            W = bsxfun(@rdivide, W, sqrt(sum(W.^2,1))); % Normalize vectors
            compMaps = sCovariance * W / (W' * sCovariance * W); % Extract components
                             
            % Plot first 5 components
            i = 1;
            figure(4), clf
            subplot(311); plot(lambdaSorted,'ks-','markersize',10,'markerfacecolor','w');
            xlabel('Component', 'FontSize', 14); ylabel('\lambda', 'FontSize', 14);
            title('Eigen Values', 'FontSize', 14);
            for iComp = 1:5

                % Force Cz to be positive to facilitate across-subject interpretation
                elecSign = sign(compMaps(elecPos, lambdaIndex(iComp))); % To reverse sign
                compMaps(:,lambdaIndex(iComp)) = compMaps(:,lambdaIndex(iComp)) * elecSign; %elecSign

                % Plot comp topography
                subplot(3,5,5+i); comp2plot = compMaps(:,lambdaIndex(iComp)); topoplot(comp2plot./max(comp2plot), chanLocs, 'maplimits', [-1 1], 'numcontour',0,'electrodes','on','shading','interp');

                 % Plot comp FFT
                tempTime = [];
                tempTime = W(:,lambdaIndex(iComp))' * data;

                tempFFT = [];

                tempFFT = abs(fft(tempTime',fftRes,1) / (length(tempTime)-1)).^2;
               
                subplot(3,5,10+i); plot(Hz,tempFFT);
                xlim = [0 25]; set(gca,'xlim',xlim);...
                xlabel('Frequency (Hz)', 'FontSize', 14) ; ylabel('Power', 'FontSize', 14);
                title(['Component ' num2str(iComp)], 'FontSize', 14)
                i = i+1;

            end
            colormap jet
            saveas(figure(4), [pathParticipant 'fig_ssepComponents.png']);
      
            comp2Keep = input('Which component should be kept ?'); %comp2Keep = 2;
            compMax   = lambdaIndex(comp2Keep);
            comp2plot = compMaps(:,compMax);
            
            %% Reconstruct component time series

            compTime = [];
            compTime = W(:,compMax)' * data;

            compFFT = [];
            compFFT = abs(fft(compTime',fftRes,1) / (length(compTime)-1)).^2;


            [M, fIndex] = max(compFFT);
            freqMax = round(Hz(fIndex),2);
            timeVector  = linspace(1, round(length(compTime(:,~isnan(compTime)))/freqEEG), length(compTime(:,~isnan(compTime))));

            figure(5)
            subplot(221); topoplot(comp2plot./max(comp2plot), chanLocs, 'maplimits', [-1 1], 'numcontour',0,'conv','off','electrodes','on','shading','interp'); colorbar;
            title('Component Topography', 'FontSize', 14);
            subplot(222); plot(timeVector, compTime(:,~isnan(compTime)));
            set(gca, 'xlim', [timeVector(1) timeVector(end)]);
            xlabel({'Time (s)'}, 'FontSize', 14),
            title('Component Time Series', 'FontSize', 14);
            subplot(2,2,[3:4]); plot(Hz,compFFT);
            xlim = [0 25]; set(gca,'xlim',xlim);...
                xlabel('Frequency (Hz)', 'FontSize', 14) ; ylabel('Power', 'FontSize', 14);
            legend(['Peak frequency = ' num2str(freqMax)], 'FontSize', 14);
            title('Component FFT', 'FontSize', 14);
            saveas(figure(5), [pathParticipant 'fig_ssepTopo.png']);

            if freqMax > 12 || freqMax < 8
                freqMax = input('What is the peak frequency ?');
            end

            %% Compute SNR spectrum
            elecFFT = dataFFT(elecPos,:);

            [compSNR,elecSNR] = deal(zeros(size(Hz)));
            bins2skip =  5;
            binsNb    = 20+bins2skip;

            % Loop over frequencies to compute SNR
            for iHz = binsNb+1:length(Hz)-binsNb-1
                numer = compFFT(iHz);
                denom = mean(compFFT([iHz-binsNb:iHz-bins2skip iHz+bins2skip:iHz+binsNb]));
                compSNR(iHz) = numer./denom;

                numer = elecFFT(iHz);
                denom = mean( elecFFT([iHz-binsNb:iHz-bins2skip iHz+bins2skip:iHz+binsNb]));
                elecSNR(iHz) = numer./denom;
            end

            figure(6), clf
            xlim = [0.5 15];
            subplot(2,2,1); topoplot(comp2plot./max(comp2plot),chanLocs,'maplimits',[-1 1],'numcontour',0,'electrodes','on','shading','interp');
            title([ 'Component at ' num2str(freqMax) ' Hz' ], 'FontSize', 14);
            subplot(2,2,2); topo2plot = dataFFT(:,dsearchn(Hz', freqMax)); topoplot(topo2plot./max(topo2plot),chanLocs,'maplimits',[-1 1],'numcontour',0,'electrodes','on','emarker2',{find(strcmpi({chanLocs.labels},electrode)) 'o' 'w' 4},'shading','interp');
            title(['Electrode Power at ' num2str(freqMax) ' Hz'], 'FontSize', 14);
            subplot(2,2,[3:4]); plot(Hz,compSNR,'ro-','linew',1,'markersize',5,'markerface','w'); hold on;
            plot(Hz,elecSNR,'ko-','linew',1,'markersize',5,'markerface','w');
            set(gca,'xlim',xlim); xlabel('Frequency (Hz)', 'FontSize', 14), ylabel('SNR', 'FontSize', 14); legend({'Component'; electrode}, 'FontSize', 14); clear xlim
            saveas(figure(6), [pathParticipant 'fig_ssepVSelectrode.png']);

            save([pathPreproc Participants{iParticipant} '/' Sessions{iSession} '/EEG/' Conditions{iCondition} '_compBrainOnly.mat'], 'compTime', 'compSNR', 'comp2plot', 'comp2Keep', 'chanLocs', 'freqMax', 'Hz', 'freqEEG');

            clear sCovariance rCovariance W Lambdas comp2plot lambdaIndex lambdaSorted timeVector...
                  rCovDistance rCovMean rCovReject rCovTemp rCovZ sCovDistance sCovMean sCovReject sCovTemp sCovZ...
                  data chanLocs elecLoc

            ALLEEG = [];

            close all
            eeglab

        end
        clear RAC

    end

end
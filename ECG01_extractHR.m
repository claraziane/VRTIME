clear all;
close all;
clc;

% Add path to getBeat function
addpath('/Users/claraziane/Documents/Repositories/projetDT/');

% Load data
ECG = readtable('/Users/claraziane/Library/CloudStorage/OneDrive-UniversitedeMontreal/Projets/VRTIME/DATA/RAW/JC/ECG/ecg_20261214_110654.csv');

figure;
plot(ECG.t_epoch, ECG.value_mV);

getHeart(ECG.value_mV, 500)
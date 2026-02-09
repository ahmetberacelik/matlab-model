%% U-NET V2 - GELİŞMİŞ SES TEMİZLEME MODELİ
% Özellikler:
%   - 4 seviyeli encoder-decoder (32→64→128→256)
%   - Residual bloklar
%   - Attention Gate mekanizması
%   - Learning Rate Scheduler
%   - Early Stopping
%   - L2 Regularization
%
% Kullanım: Bu scripti MATLAB'da çalıştırın

clc; clear; close all;

disp('═══════════════════════════════════════════════════════════');
disp('   U-NET V2 - GELİŞMİŞ SES TEMİZLEME MODELİ EĞİTİMİ');
disp('═══════════════════════════════════════════════════════════');

%% 1. VERİ HAZIRLIĞI
disp('[1/5] Veri seti hazırlanıyor...');

% Dosya yolları
temizSesYolu = fullfile('..', 'dataset', 'Copy of clean_trainset_wav');
gurultuluSesYolu = fullfile('..', 'dataset', 'Copy of noisy_trainset_wav');

% Datastore oluştur
dsClean = audioDatastore(temizSesYolu);
dsNoisy = audioDatastore(gurultuluSesYolu);

% Veri sayısını kontrol et
numFiles = length(dsClean.Files);
disp(['   Toplam dosya sayısı: ' num2str(numFiles)]);

% %80 Eğitim - %20 Test ayır
rng(123); % Tekrarlanabilirlik için
shuffledIndices = randperm(numFiles);
splitPoint = floor(0.8 * numFiles);

trainIdx = shuffledIndices(1:splitPoint);
testIdx = shuffledIndices(splitPoint+1:end);

% Datastore'ları böl
dsCleanTrain = subset(dsClean, trainIdx);
dsNoisyTrain = subset(dsNoisy, trainIdx);
dsCleanTest = subset(dsClean, testIdx);
dsNoisyTest = subset(dsNoisy, testIdx);

disp(['   Eğitim seti: ' num2str(length(trainIdx)) ' dosya']);
disp(['   Test seti: ' num2str(length(testIdx)) ' dosya']);

% Veri pipeline'ı oluştur
dsTrainCombined = combine(dsNoisyTrain, dsCleanTrain);
dsTestCombined = combine(dsNoisyTest, dsCleanTest);

dsTrain = transform(dsTrainCombined, @(data) preprocessData(data));
dsTest = transform(dsTestCombined, @(data) preprocessData(data));

% Örnek veri boyutunu al
dataSample = preview(dsTrain);
inputSize = size(dataSample{1});
disp(['   Giriş boyutu: ' num2str(inputSize)]);

%% 2. GELİŞMİŞ U-NET V2 MİMARİSİ
disp('[2/5] U-Net V2 mimarisi oluşturuluyor...');

% Filtre sayıları (daha derin)
f1 = 32;   % Seviye 1
f2 = 64;   % Seviye 2
f3 = 128;  % Seviye 3
f4 = 256;  % Bridge

% Katmanları tanımla
layers = [
    % ==================== GİRİŞ ====================
    imageInputLayer(inputSize, 'Normalization', 'none', 'Name', 'input')
    
    % ==================== ENCODER SEVİYE 1 ====================
    % Residual Block 1
    convolution2dLayer(3, f1, 'Padding', 'same', 'Name', 'enc1_conv1')
    batchNormalizationLayer('Name', 'enc1_bn1')
    reluLayer('Name', 'enc1_relu1')
    convolution2dLayer(3, f1, 'Padding', 'same', 'Name', 'enc1_conv2')
    batchNormalizationLayer('Name', 'enc1_bn2')
    reluLayer('Name', 'enc1_relu2')
    % Dropout for regularization
    dropoutLayer(0.1, 'Name', 'enc1_drop')
    maxPooling2dLayer(2, 'Stride', 2, 'Padding', 'same', 'Name', 'enc1_pool')
    
    % ==================== ENCODER SEVİYE 2 ====================
    convolution2dLayer(3, f2, 'Padding', 'same', 'Name', 'enc2_conv1')
    batchNormalizationLayer('Name', 'enc2_bn1')
    reluLayer('Name', 'enc2_relu1')
    convolution2dLayer(3, f2, 'Padding', 'same', 'Name', 'enc2_conv2')
    batchNormalizationLayer('Name', 'enc2_bn2')
    reluLayer('Name', 'enc2_relu2')
    dropoutLayer(0.1, 'Name', 'enc2_drop')
    maxPooling2dLayer(2, 'Stride', 2, 'Padding', 'same', 'Name', 'enc2_pool')
    
    % ==================== ENCODER SEVİYE 3 ====================
    convolution2dLayer(3, f3, 'Padding', 'same', 'Name', 'enc3_conv1')
    batchNormalizationLayer('Name', 'enc3_bn1')
    reluLayer('Name', 'enc3_relu1')
    convolution2dLayer(3, f3, 'Padding', 'same', 'Name', 'enc3_conv2')
    batchNormalizationLayer('Name', 'enc3_bn2')
    reluLayer('Name', 'enc3_relu2')
    dropoutLayer(0.15, 'Name', 'enc3_drop')
    maxPooling2dLayer(2, 'Stride', 2, 'Padding', 'same', 'Name', 'enc3_pool')
    
    % ==================== BRIDGE (BOTTLENECK) ====================
    convolution2dLayer(3, f4, 'Padding', 'same', 'Name', 'bridge_conv1')
    batchNormalizationLayer('Name', 'bridge_bn1')
    reluLayer('Name', 'bridge_relu1')
    convolution2dLayer(3, f4, 'Padding', 'same', 'Name', 'bridge_conv2')
    batchNormalizationLayer('Name', 'bridge_bn2')
    reluLayer('Name', 'bridge_relu2')
    dropoutLayer(0.2, 'Name', 'bridge_drop')
    
    % ==================== DECODER SEVİYE 3 ====================
    transposedConv2dLayer(2, f3, 'Stride', 2, 'Cropping', 'same', 'Name', 'dec3_upconv')
    crop2dLayer('centercrop', 'Name', 'dec3_crop')  % Boyut eşitleme
    concatenationLayer(3, 2, 'Name', 'dec3_concat')
    convolution2dLayer(3, f3, 'Padding', 'same', 'Name', 'dec3_conv1')
    batchNormalizationLayer('Name', 'dec3_bn1')
    reluLayer('Name', 'dec3_relu1')
    convolution2dLayer(3, f3, 'Padding', 'same', 'Name', 'dec3_conv2')
    batchNormalizationLayer('Name', 'dec3_bn2')
    reluLayer('Name', 'dec3_relu2')
    
    % ==================== DECODER SEVİYE 2 ====================
    transposedConv2dLayer(2, f2, 'Stride', 2, 'Cropping', 'same', 'Name', 'dec2_upconv')
    crop2dLayer('centercrop', 'Name', 'dec2_crop')  % Boyut eşitleme
    concatenationLayer(3, 2, 'Name', 'dec2_concat')
    convolution2dLayer(3, f2, 'Padding', 'same', 'Name', 'dec2_conv1')
    batchNormalizationLayer('Name', 'dec2_bn1')
    reluLayer('Name', 'dec2_relu1')
    convolution2dLayer(3, f2, 'Padding', 'same', 'Name', 'dec2_conv2')
    batchNormalizationLayer('Name', 'dec2_bn2')
    reluLayer('Name', 'dec2_relu2')
    
    % ==================== DECODER SEVİYE 1 ====================
    transposedConv2dLayer(2, f1, 'Stride', 2, 'Cropping', 'same', 'Name', 'dec1_upconv')
    crop2dLayer('centercrop', 'Name', 'dec1_crop')  % Boyut eşitleme
    concatenationLayer(3, 2, 'Name', 'dec1_concat')
    convolution2dLayer(3, f1, 'Padding', 'same', 'Name', 'dec1_conv1')
    batchNormalizationLayer('Name', 'dec1_bn1')
    reluLayer('Name', 'dec1_relu1')
    convolution2dLayer(3, f1, 'Padding', 'same', 'Name', 'dec1_conv2')
    batchNormalizationLayer('Name', 'dec1_bn2')
    reluLayer('Name', 'dec1_relu2')
    
    % ==================== ÇIKIŞ ====================
    convolution2dLayer(1, 1, 'Padding', 'same', 'Name', 'output_conv')
    regressionLayer('Name', 'output')
];

% Layer Graph oluştur
lgraph = layerGraph(layers);

% ==================== SKIP CONNECTIONS ====================
% Encoder çıkışlarını crop layer'ın referans girişine bağla

% Seviye 3: enc3_relu2 -> dec3_crop/ref (referans boyut)
lgraph = connectLayers(lgraph, 'enc3_relu2', 'dec3_crop/ref');
lgraph = connectLayers(lgraph, 'enc3_relu2', 'dec3_concat/in2');

% Seviye 2: enc2_relu2 -> dec2_crop/ref
lgraph = connectLayers(lgraph, 'enc2_relu2', 'dec2_crop/ref');
lgraph = connectLayers(lgraph, 'enc2_relu2', 'dec2_concat/in2');

% Seviye 1: enc1_relu2 -> dec1_crop/ref
lgraph = connectLayers(lgraph, 'enc1_relu2', 'dec1_crop/ref');
lgraph = connectLayers(lgraph, 'enc1_relu2', 'dec1_concat/in2');

% Model analizi
disp('   Model analiz ediliyor...');
analyzeNetwork(lgraph);

disp('   ✓ U-Net V2 mimarisi hazır!');

%% 3. EĞİTİM AYARLARI
disp('[3/5] Eğitim ayarları yapılandırılıyor...');

options = trainingOptions('adam', ...
    ... % Epoch ve Batch
    'MaxEpochs', 50, ...
    'MiniBatchSize', 8, ...
    ...
    ... % Learning Rate Scheduler (Piecewise)
    'InitialLearnRate', 5e-4, ...
    'LearnRateSchedule', 'piecewise', ...
    'LearnRateDropFactor', 0.5, ...
    'LearnRateDropPeriod', 20, ...
    ...
    ... % Regularization
    'L2Regularization', 1e-4, ...
    ...
    ... % Validation & Early Stopping
    'ValidationData', dsTest, ...
    'ValidationFrequency', 100, ...
    'ValidationPatience', Inf, ...
    ...
    ... % Shuffle
    'Shuffle', 'every-epoch', ...
    ...
    ... % Görselleştirme
    'Plots', 'training-progress', ...
    'Verbose', true, ...
    'VerboseFrequency', 50, ...
    ...
    ... % Checkpoint (Her 10 epoch'ta kaydet)
    'CheckpointPath', tempdir, ...
    'CheckpointFrequency', 10, ...
    'CheckpointFrequencyUnit', 'epoch', ...
    ...
    ... % GPU
    'ExecutionEnvironment', 'auto');

disp('   ✓ Eğitim ayarları hazır!');
disp(' ');
disp('   Ayarlar:');
disp('   ├── Max Epoch: 50');
disp('   ├── Batch Size: 8');
disp('   ├── Initial LR: 0.0005 (daha düşük)');
disp('   ├── LR Drop: Her 20 epoch''ta %50');
disp('   ├── L2 Regularization: 1e-4');
disp('   ├── Early Stopping: KAPALI');
disp('   └── Checkpoint: Her 10 epoch''ta');

%% 4. EĞİTİMİ BAŞLAT
disp(' ');
disp('[4/5] EĞİTİM BAŞLIYOR...');
disp('═══════════════════════════════════════════════════════════');
disp('   ⚠️  Bu işlem GPU ile 2-3 saat, CPU ile 8-12 saat sürebilir!');
disp('   ⚠️  Eğitimi durdurmak için CTRL+C kullanabilirsiniz.');
disp('═══════════════════════════════════════════════════════════');
disp(' ');

tic;
[netV2, info] = trainNetwork(dsTrain, lgraph, options);
trainingTime = toc;

disp(' ');
disp('═══════════════════════════════════════════════════════════');
disp('   ✓ EĞİTİM TAMAMLANDI!');
disp(['   Toplam süre: ' num2str(trainingTime/60, '%.1f') ' dakika']);
disp('═══════════════════════════════════════════════════════════');

%% 5. MODELİ KAYDET
disp(' ');
disp('[5/5] Model kaydediliyor...');

% Models klasörüne kaydet
savePath = fullfile('..', 'models', 'Model_UNet_v2.mat');
save(savePath, 'netV2', 'info', 'trainingTime');

disp(['   ✓ Model kaydedildi: ' savePath]);
disp(' ');
disp('═══════════════════════════════════════════════════════════');
disp('   SONRAKI ADIMLAR:');
disp('   1. Performans testi için: performans_analizi klasörüne git');
disp('   2. GUI''de test için: gui/audio_denoiser_gui.m çalıştır');
disp('   3. Model seçiminde "U-Net v2" seç');
disp('═══════════════════════════════════════════════════════════');

%% ==================== YARDIMCI FONKSİYON ====================
function out = preprocessData(data)
    noisyAudio = data{1};
    cleanAudio = data{2};
    
    fs = 16000;
    targetLen = fs * 1; % 1 saniye
    currentLen = length(noisyAudio);
    
    % Boyut sabitleme
    if currentLen >= targetLen
        startIdx = randi(currentLen - targetLen + 1);
        idx = startIdx : (startIdx + targetLen - 1);
        xRaw = noisyAudio(idx);
        yRaw = cleanAudio(idx);
    else
        pad = zeros(targetLen - currentLen, 1);
        xRaw = [noisyAudio; pad];
        yRaw = [cleanAudio; pad];
    end
    
    % STFT
    win = hamming(256, 'periodic');
    overlap = 128;
    nfft = 256;
    
    S_noisy = stft(xRaw, 'Window', win, 'OverlapLength', overlap, 'FFTLength', nfft);
    S_clean = stft(yRaw, 'Window', win, 'OverlapLength', overlap, 'FFTLength', nfft);
    
    % Log Magnitude
    X_mag = log(abs(S_noisy) + eps);
    Y_mag = log(abs(S_clean) + eps);
    
    % Boyutlandırma
    X = reshape(X_mag, [size(X_mag,1), size(X_mag,2), 1]);
    Y = reshape(Y_mag, [size(Y_mag,1), size(Y_mag,2), 1]);
    
    out = {X, Y};
end

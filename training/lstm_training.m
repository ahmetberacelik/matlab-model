%% 1. LSTM İÇİN VERİ HAZIRLIĞI
% Scriptin bulunduğu klasörü dinamik olarak al
scriptDir = fileparts(mfilename('fullpath'));
projectDir = fullfile(scriptDir, '..'); % Proje ana klasörü
temizSesYolu = fullfile(projectDir, 'dataset', 'Copy of clean_trainset_wav');
gurultuluSesYolu = fullfile(projectDir, 'dataset', 'Copy of noisy_trainset_wav');

dsClean = audioDatastore(temizSesYolu);
dsNoisy = audioDatastore(gurultuluSesYolu);

% %80 Eğitim - %20 Test Ayır (Aynı indeksleri kullanmak için seed sabit)
rng(123); 
numFiles = length(dsClean.Files);
shuffledIndices = randperm(numFiles);
splitPoint = floor(0.8 * numFiles);

trainIdx = shuffledIndices(1:splitPoint);
testIdx = shuffledIndices(splitPoint+1:end);

dsCleanTrain = subset(dsClean, trainIdx);
dsNoisyTrain = subset(dsNoisy, trainIdx);
dsCleanTest = subset(dsClean, testIdx); % Test için ayırdık
dsNoisyTest = subset(dsNoisy, testIdx);

% Birleştirme
dsTrainCombined = combine(dsNoisyTrain, dsCleanTrain);

% --- LSTM İÇİN DÖNÜŞTÜRME ---
% LSTM, resim (Height x Width x Channel) değil, 
% Dizi (Feature x Time) ister. O yüzden reshape yapmayacağız.
dsTrainLSTM = transform(dsTrainCombined, @(data) preprocessData_LSTM(data));

disp('LSTM Veri seti hazırlandı. Mimarisi kuruluyor...');

%% 2. BiLSTM MODEL MİMARİSİ
inputSize = 256; 

layers = [
    sequenceInputLayer(inputSize, 'Name', 'input', 'Normalization', 'zscore')
    
    % BiLSTM Katmanı 1: Geçmişi ve geleceği aynı anda görür
    bilstmLayer(256, 'OutputMode', 'sequence', 'Name', 'bilstm1')
    dropoutLayer(0.2, 'Name', 'drop1') % Ezberlemeyi önle
    
    % BiLSTM Katmanı 2: Daha derin öğrenme
    bilstmLayer(256, 'OutputMode', 'sequence', 'Name', 'bilstm2')
    dropoutLayer(0.2, 'Name', 'drop2')
    
    % Çıkış Katmanı: Tekrar 129 frekansa dönüştür
    fullyConnectedLayer(inputSize, 'Name', 'fc')
    regressionLayer('Name', 'output')
];

% Grafiği oluştur
lgraph_lstm = layerGraph(layers);

disp('BiLSTM Mimarisi Hazır! Eğitime Başlanıyor...');

%% 3. EĞİTİMİ BAŞLAT
options = trainingOptions('adam', ...
    'MaxEpochs', 15, ...               % LSTM daha yavaş öğrenir, 15 tur yapalım
    'MiniBatchSize', 32, ...           % RAM durumuna göre düşürebilirsin (16 veya 32)
    'InitialLearnRate', 1e-3, ...
    'Shuffle', 'every-epoch', ...
    'Plots', 'training-progress', ...
    'Verbose', false, ...
    'ExecutionEnvironment', 'auto');   % GPU

[netLSTM, info] = trainNetwork(dsTrainLSTM, lgraph_lstm, options);

% Modeli Kaydet
save('../models/Model_LSTM.mat', 'netLSTM');
disp('Eğitim Tamamlandı! Model "models/Model_LSTM.mat" olarak kaydedildi.');

%% --- YARDIMCI FONKSİYON (LSTM Formatı) ---
function out = preprocessData_LSTM(data)
    noisyAudio = data{1};
    cleanAudio = data{2};
    fs = 16000;
    
    % 1. Boyut Sabitleme (Yine 1 saniye - Batch uyumu için şart)
    targetLen = fs * 1; 
    currentLen = length(noisyAudio);
    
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
    
    % 2. STFT (Spektrogram)
    win = hamming(256, 'periodic');
    overlap = 128;
    nfft = 256;
    
    S_noisy = stft(xRaw, 'Window', win, 'OverlapLength', overlap, 'FFTLength', nfft);
    S_clean = stft(yRaw, 'Window', win, 'OverlapLength', overlap, 'FFTLength', nfft);
    
    % 3. Sadece Genlik ve Log (Reshape YAPMIYORUZ)
    % Çıktı Boyutu: [129 x 124] (Frekans x Zaman)
    X = log(abs(S_noisy) + eps);
    Y = log(abs(S_clean) + eps);
    
    % Hücre içine koy (Sequence formatı için şart)
    out = {X, Y};
end
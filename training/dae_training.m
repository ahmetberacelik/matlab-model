%% 3. MODEL: DENOISING AUTOENCODER (DAE) - DÜZ CNN
% Bu model, U-Net'in "Köprüleri (Skip Connections)" olmayan halidir.
% Amacı: U-Net'in başarısının köprülerden geldiğini kanıtlamaktır.

% --- VERİ HAZIRLIĞI (U-Net ile aynı mantık) ---
% Eğer workspace'de dsTrain varsa tekrar hazırlamaya gerek yok.
if ~exist('dsTrain', 'var')
    disp('Veri seti yükleniyor...');
    run('../veri_hazirlama.m'); % veri_hazirlama.m dosyasını çağır
end

% Veriden bir örnek alıp boyutu görelim
dataSample = preview(dsTrain); 
inputSize = size(dataSample{1}); 
disp(['Giriş Boyutu: ', num2str(inputSize)]);

%% MODEL MİMARİSİ (Düz Boru Hattı)
layers = [
    imageInputLayer(inputSize, 'Normalization', 'none', 'Name', 'input')

    % --- ENCODER (Sıkıştırma) ---
    convolution2dLayer(3, 16, 'Padding', 'same', 'Name', 'conv1')
    batchNormalizationLayer('Name', 'bn1')
    reluLayer('Name', 'relu1')
    maxPooling2dLayer(2, 'Stride', 2, 'Padding', 'same', 'Name', 'pool1')
    
    convolution2dLayer(3, 32, 'Padding', 'same', 'Name', 'conv2')
    batchNormalizationLayer('Name', 'bn2')
    reluLayer('Name', 'relu2')
    maxPooling2dLayer(2, 'Stride', 2, 'Padding', 'same', 'Name', 'pool2')

    % --- BOTTLENECK (En Dar Boğaz) ---
    convolution2dLayer(3, 64, 'Padding', 'same', 'Name', 'bottleneck')
    reluLayer('Name', 'relu_bot')

    % --- DECODER (Geri Açma) ---
    % DİKKAT: Burada 'Concatenation' (Birleştirme) ve 'Bridge' yok!
    % Sadece dümdüz yukarı çıkıyoruz.
    
    transposedConv2dLayer(2, 32, 'Stride', 2, 'Cropping', 'same', 'Name', 'up1')
    convolution2dLayer(3, 32, 'Padding', 'same', 'Name', 'conv3') % Düzenleme
    reluLayer('Name', 'relu3')

    transposedConv2dLayer(2, 16, 'Stride', 2, 'Cropping', 'same', 'Name', 'up2')
    convolution2dLayer(3, 16, 'Padding', 'same', 'Name', 'conv4') % Düzenleme
    reluLayer('Name', 'relu4')

    % --- ÇIKIŞ ---
    convolution2dLayer(1, 1, 'Padding', 'same', 'Name', 'convOut')
    regressionLayer('Name', 'output')
];

% Bu modelde karmaşık bağlantılar olmadığı için layerGraph'a gerek yok
% ama standart olsun diye layerGraph'a çevirebiliriz.
lgraph_dae = layerGraph(layers);

disp('DAE (Düz CNN) Mimarisi Hazır! Eğitime Başlanıyor...');

%% EĞİTİM AYARLARI
options = trainingOptions('adam', ...
    'MaxEpochs', 10, ...                % Karşılaştırma adil olsun diye U-Net ile aynı (10)
    'MiniBatchSize', 32, ...
    'InitialLearnRate', 1e-3, ...
    'Shuffle', 'every-epoch', ...
    'Plots', 'training-progress', ...
    'ValidationData', dsTest, ...
    'ValidationFrequency', 50, ...
    'Verbose', false, ...
    'ExecutionEnvironment', 'auto');

% Eğitimi Başlat
[netDAE, info] = trainNetwork(dsTrain, lgraph_dae, options);

% Kaydet
save('../models/Model_DAE.mat', 'netDAE');
disp('Eğitim Tamamlandı! Model "models/Model_DAE.mat" olarak kaydedildi.');
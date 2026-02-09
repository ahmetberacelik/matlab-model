%% AŞAMA 4: U-Net Model Mimarisi Tasarımı

% Önce veriden bir örnek çekiyoruz
dataSample = preview(dsTrain); 

% Paketin ilk elemanını (Gürültülü Resim) alıyoruz
ornekResim = dataSample{1}; 

% Şimdi bu resmin boyutunu ölçüyoruz (Örn: 256 x 124 x 1)
inputSize = size(ornekResim);

disp(['Algılanan Giriş Boyutu: ', num2str(inputSize)]);
% -----------------------

% --- 1. Katmanları Tanımla ---
layers = [
    % GİRİŞ KATMANI
    imageInputLayer(inputSize, 'Normalization', 'none', 'Name', 'input')

    % --- ENCODER (AŞAĞI İNİŞ - SIKIŞTIRMA) ---
    
    % Seviye 1
    convolution2dLayer(3, 16, 'Padding', 'same', 'Name', 'conv1_1')
    batchNormalizationLayer('Name', 'bn1_1')
    reluLayer('Name', 'relu1_1')
    maxPooling2dLayer(2, 'Stride', 2, 'Padding', 'same', 'Name', 'pool1') % Boyut yarıya iner
    
    % Seviye 2
    convolution2dLayer(3, 32, 'Padding', 'same', 'Name', 'conv2_1')
    batchNormalizationLayer('Name', 'bn2_1')
    reluLayer('Name', 'relu2_1')
    maxPooling2dLayer(2, 'Stride', 2, 'Padding', 'same', 'Name', 'pool2') % Boyut yarıya iner

    % --- BRIDGE (KÖPRÜ - EN ALT KATMAN) ---
    convolution2dLayer(3, 64, 'Padding', 'same', 'Name', 'conv_bridge')
    batchNormalizationLayer('Name', 'bn_bridge')
    reluLayer('Name', 'relu_bridge')

    % --- DECODER (YUKARI ÇIKIŞ - GENİŞLETME) ---
    
    % Seviye 2 (Yukarı)
    transposedConv2dLayer(2, 32, 'Stride', 2, 'Cropping', 'same', 'Name', 'up2') % Boyut iki katına çıkar
    concatenationLayer(3, 2, 'Name', 'concat2') % KÖPRÜ BAĞLANTISI
    convolution2dLayer(3, 32, 'Padding', 'same', 'Name', 'conv2_2')
    reluLayer('Name', 'relu2_2')

    % Seviye 1 (Yukarı)
    transposedConv2dLayer(2, 16, 'Stride', 2, 'Cropping', 'same', 'Name', 'up1') % Boyut iki katına çıkar
    concatenationLayer(3, 2, 'Name', 'concat1') % KÖPRÜ BAĞLANTISI
    convolution2dLayer(3, 16, 'Padding', 'same', 'Name', 'conv1_2')
    reluLayer('Name', 'relu1_2')

    % --- ÇIKIŞ KATMANI ---
    convolution2dLayer(1, 1, 'Padding', 'same', 'Name', 'convOut') % Tek kanala düşür
    regressionLayer('Name', 'output')
];

% --- 2. Grafiği Oluştur ve Bağlantıları Yap ---
lgraph = layerGraph(layers);

% Skip Connection (Köprüleri) Bağlıyoruz
% Encoder'daki 'relu' çıkışını, Decoder'daki 'concat' girişine bağlıyoruz.

% Seviye 2 Köprüsü: relu2_1 -> concat2/in2
lgraph = connectLayers(lgraph, 'relu2_1', 'concat2/in2');

% Seviye 1 Köprüsü: relu1_1 -> concat1/in2
lgraph = connectLayers(lgraph, 'relu1_1', 'concat1/in2');

% --- 3. Modeli Analiz Et ---
disp('Model Mimarisi Oluşturuldu. Analiz ediliyor...');

% Eğer hata varsa burada uyarı verir
analyzeNetwork(lgraph);

disp('U-Net başarıyla kuruldu! Eğitime hazır.');
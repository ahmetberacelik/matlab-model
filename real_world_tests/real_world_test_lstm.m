%% LSTM MODELİ GERÇEK DÜNYA TESTİ
% --- 1. YOL VE BAĞIMLILIK AYARLARI ---
addpath('..'); % Üst klasörü gör
addpath('../utils');
addpath('../models');

% Model Kontrolü
if ~exist('netLSTM', 'var')
    disp('>> netLSTM hafızada yok. Model aranıyor...');
    if exist('Model_LSTM.mat', 'file')
        load('../models/Model_LSTM.mat');
    elseif exist('../Model_LSTM.mat', 'file')
        load('../models/Model_LSTM.mat');
    else
        error('HATA: Model_LSTM.mat bulunamadı!');
    end
    disp('>> LSTM Modeli yüklendi.');
end

% Veri Seti Kontrolü
if ~exist('dsNoisyTest', 'var')
    if exist('../veri_hazirlama.m', 'file'); run('../veri_hazirlama.m');
    else; error('HATA: veri_hazirlama.m bulunamadı!'); end
end

% --- KAYIT YERİ ---
outputFolder = fullfile(pwd, 'LSTM outputs'); % Klasörün yanına kaydet
if ~exist(outputFolder, 'dir'); mkdir(outputFolder); end

% 2. İşlem Başlıyor
idx = randi(length(dsNoisyTest.Files)); 
[noisyAudio, info] = read(subset(dsNoisyTest, idx));
[cleanAudio, ~]    = read(subset(dsCleanTest, idx));

disp(['Seçilen Dosya: ', info.FileName]);

% LSTM Temizliği
disp('LSTM Modeli işliyor...');
denoisedAudio = denoise_flexible_lstm(netLSTM, noisyAudio);

% Eşitleme
minLen = min([length(denoisedAudio), length(cleanAudio), length(noisyAudio)]);
denoisedAudio = denoisedAudio(1:minLen);
cleanAudio = cleanAudio(1:minLen);
noisyAudio = noisyAudio(1:minLen);

% Kaydet
fs = 16000;
audiowrite(fullfile(outputFolder, 'Test_LSTM_Gurultulu.wav'), noisyAudio, fs);
audiowrite(fullfile(outputFolder, 'Test_LSTM_Temizlenmis.wav'), denoisedAudio, fs);
audiowrite(fullfile(outputFolder, 'Test_LSTM_Gercek.wav'), cleanAudio, fs);

% Grafik
t = (0:length(noisyAudio)-1)/fs; 
figure('Name', 'LSTM Temizleme Sonucu', 'NumberTitle', 'off');
subplot(3,1,1); plot(t, noisyAudio); title('1. Gürültülü'); ylim([-1 1]);
subplot(3,1,2); plot(t, denoisedAudio); title('2. LSTM Temizliği'); ylim([-1 1]);
subplot(3,1,3); plot(t, cleanAudio); title('3. Gerçek Ses'); ylim([-1 1]);

% Dinleme
disp('------------------------------------------------');
disp('>>> 1. Gürültülü Ses...'); sound(noisyAudio, fs); pause(length(noisyAudio)/fs + 1);
disp('>>> 2. LSTM TEMİZLİĞİ...'); sound(denoisedAudio, fs); pause(length(denoisedAudio)/fs + 1);
disp('>>> 3. Gerçek Temiz Ses...'); sound(cleanAudio, fs);
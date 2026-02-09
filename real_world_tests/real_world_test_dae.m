%% DAE GERÇEK DÜNYA TESTİ 

% --- 1. YOL VE BAĞIMLILIK AYARLARI ---
addpath('..'); % Üst klasörü gör
addpath('../utils');
addpath('../models');

% Model Kontrolü
if ~exist('netDAE', 'var')
    disp('>> netDAE hafızada yok. Model aranıyor...');
    if exist('Model_DAE.mat', 'file')
        load('../models/Model_DAE.mat');
    elseif exist('../Model_DAE.mat', 'file')
        load('../models/Model_DAE.mat');
    else
        error('HATA: Model_DAE.mat bulunamadı!');
    end
    disp('>> DAE Modeli yüklendi.');
end

% Veri Seti Kontrolü
if ~exist('dsNoisyTest', 'var')
    if exist('../veri_hazirlama.m', 'file'); run('../veri_hazirlama.m');
    else; error('HATA: veri_hazirlama.m bulunamadı!'); end
end

% --- KAYIT YERİ ---
outputFolder = fullfile(pwd, 'DAE outputs');
if ~exist(outputFolder, 'dir'); mkdir(outputFolder); end

% 2. İşlem
idx = randi(length(dsNoisyTest.Files)); 
[noisyAudio, info] = read(subset(dsNoisyTest, idx));
[cleanAudio, ~]    = read(subset(dsCleanTest, idx));

disp(['Seçilen Dosya: ', info.FileName]);

% DAE Temizliği (denoise_flexible üst klasörde)
disp('DAE Modeli işliyor...');
denoisedAudio = denoise_flexible(netDAE, noisyAudio);

% Eşitleme
minLen = min([length(denoisedAudio), length(cleanAudio), length(noisyAudio)]);
denoisedAudio = denoisedAudio(1:minLen);
cleanAudio = cleanAudio(1:minLen);
noisyAudio = noisyAudio(1:minLen);

% Kaydet
fs = 16000;
audiowrite(fullfile(outputFolder, 'Test_DAE_Gurultulu.wav'), noisyAudio, fs);
audiowrite(fullfile(outputFolder, 'Test_DAE_Temizlenmis.wav'), denoisedAudio, fs);
audiowrite(fullfile(outputFolder, 'Test_DAE_Gercek.wav'), cleanAudio, fs);

% Grafik
t = (0:length(noisyAudio)-1)/fs; 
figure('Name', 'DAE Sonuçları', 'NumberTitle', 'off');
subplot(3,1,1); plot(t, noisyAudio); title('1. Gürültülü'); ylim([-1 1]);
subplot(3,1,2); plot(t, denoisedAudio); title('2. DAE Temizliği'); ylim([-1 1]);
subplot(3,1,3); plot(t, cleanAudio); title('3. Gerçek Ses'); ylim([-1 1]);

% Dinleme
disp('------------------------------------------------');
disp('>>> 1. Gürültülü Ses...'); sound(noisyAudio, fs); pause(length(noisyAudio)/fs + 1);
disp('>>> 2. DAE TEMİZLİĞİ...'); sound(denoisedAudio, fs); pause(length(denoisedAudio)/fs + 1);
disp('>>> 3. Gerçek Temiz Ses...'); sound(cleanAudio, fs);
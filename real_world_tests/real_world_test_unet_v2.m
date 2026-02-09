%% GERÇEK DÜNYA TESTİ (U-NET V2)
% Üst klasördeki 'Model_UNet_v2.mat' ve yardımcı fonksiyonları kullanır.

% --- 1. YOL VE BAĞIMLILIK AYARLARI ---
addpath('..'); % Bir üst klasördeki dosyaları gör
addpath('../utils');
addpath('../models');

% Model Kontrolü ve Yükleme
if ~exist('netV2', 'var')
    disp('>> netV2 modeli hafızada yok. Model aranıyor...');
    if exist('../models/Model_UNet_v2.mat', 'file')
        load('../models/Model_UNet_v2.mat');
    else
        error('HATA: Model_UNet_v2.mat dosyası bulunamadı! Önce eğitimi tamamlayın.');
    end
    disp('>> U-Net V2 modeli başarıyla yüklendi.');
end

% Veri Seti Kontrolü (Hafızada yoksa üst klasörden çağır)
if ~exist('dsNoisyTest', 'var')
    disp('>> Test verisi (dsNoisyTest) bulunamadı. veri_hazirlama.m çalıştırılıyor...');
    if exist('../veri_hazirlama.m', 'file')
        run('../veri_hazirlama.m');
    else
        error('HATA: veri_hazirlama.m bulunamadı!');
    end
end

% --- KAYIT YERİ AYARLARI ---
outputFolder = fullfile(pwd, 'U-Net_v2 outputs');

if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
    disp(['>> Klasör oluşturuldu: ', outputFolder]);
else
    disp(['>> Kayıt yeri: ', outputFolder]);
end

% --- 2. Test setinden rastgele bir dosya seçelim ---
idx = randi(length(dsNoisyTest.Files)); 

[noisyAudio, info] = read(subset(dsNoisyTest, idx));
[cleanAudio, ~]    = read(subset(dsCleanTest, idx));

disp('══════════════════════════════════════════════════════════');
disp('   U-NET V2 GERÇEK DÜNYA TESTİ');
disp('══════════════════════════════════════════════════════════');
disp(['Seçilen Dosya: ', info.FileName]);
disp(['Ses Süresi: ', num2str(length(noisyAudio)/16000), ' saniye']);

% --- 3. U-Net V2 ile temizleme ---
disp('Yapay Zeka (U-Net V2) tüm dosyayı işliyor...');

% denoise_flexible fonksiyonu U-Net v2 için de çalışır
denoisedAudio = denoise_flexible(netV2, noisyAudio);

% Boyut Eşitleme
minLen = min([length(denoisedAudio), length(cleanAudio), length(noisyAudio)]);
denoisedAudio = denoisedAudio(1:minLen);
cleanAudio = cleanAudio(1:minLen);
noisyAudio = noisyAudio(1:minLen);

% --- 4. Dosyaları Kaydet ---
fs = 16000;
audiowrite(fullfile(outputFolder, 'Test_UNetV2_Gurultulu.wav'), noisyAudio, fs);
audiowrite(fullfile(outputFolder, 'Test_UNetV2_Temizlenmis.wav'), denoisedAudio, fs);
audiowrite(fullfile(outputFolder, 'Test_UNetV2_Gercek.wav'), cleanAudio, fs);

disp('Dosyalar başarıyla kaydedildi!');

% --- 5. Grafik ---
t = (0:length(noisyAudio)-1)/fs; 
figure('Name', 'U-Net V2 Gerçek Dünya Testi', 'NumberTitle', 'off', 'Color', [0.15 0.15 0.18]);

subplot(3,1,1); 
plot(t, noisyAudio, 'Color', [0.95 0.75 0.20]); 
title('1. Gürültülü Ses', 'Color', 'white'); 
ylim([-1 1]); 
set(gca, 'Color', [0.2 0.2 0.22], 'XColor', 'white', 'YColor', 'white');

subplot(3,1,2); 
plot(t, denoisedAudio, 'Color', [0.30 0.85 0.50]); 
title('2. U-Net V2 Temizliği', 'Color', 'white'); 
ylim([-1 1]);
set(gca, 'Color', [0.2 0.2 0.22], 'XColor', 'white', 'YColor', 'white');

subplot(3,1,3); 
plot(t, cleanAudio, 'Color', [0.30 0.69 0.93]); 
title('3. Gerçek Temiz Ses', 'Color', 'white'); 
ylim([-1 1]);
set(gca, 'Color', [0.2 0.2 0.22], 'XColor', 'white', 'YColor', 'white');

% --- 6. Sesleri Çal ---
disp('══════════════════════════════════════════════════════════');
disp('Dosyalar kaydedildi! Sırayla çalınıyor...');
disp('══════════════════════════════════════════════════════════');

disp('>>> 1. Gürültülü Ses...'); 
sound(noisyAudio, fs); 
pause(length(noisyAudio)/fs + 1);

disp('>>> 2. U-NET V2 TEMİZLİĞİ...'); 
sound(denoisedAudio, fs); 
pause(length(denoisedAudio)/fs + 1);

disp('>>> 3. Gerçek Temiz Ses...'); 
sound(cleanAudio, fs);

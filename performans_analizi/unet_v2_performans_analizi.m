%% U-NET V2 PERFORMANS ANALİZİ
% Bu script eğitilmiş 'netV2' modelini kullanarak TÜM test setini analiz eder.

% --- YOL TANIMLAMA ---
addpath('..'); 
addpath('../utils');
addpath('../models');

% --- MODEL YÜKLEME ---
if ~exist('netV2', 'var')
    disp('>> netV2 hafızada yok. Model yükleniyor...');
    if exist('../models/Model_UNet_v2.mat', 'file')
        load('../models/Model_UNet_v2.mat');
    else
        error('HATA: Model_UNet_v2.mat bulunamadı! Önce eğitimi tamamlayın.');
    end
    disp('>> Model başarıyla yüklendi.');
end

% --- VERİ SETİ KONTROLÜ ---
if ~exist('dsNoisyTest', 'var')
    disp('>> Test verisi bulunamadı. veri_hazirlama.m çalıştırılıyor...');
    run('../veri_hazirlama.m');
end

% Test dosyası sayısı
tumDosyalar = length(dsNoisyTest.Files);
disp(['U-Net V2 için ', num2str(tumDosyalar), ' dosya analiz ediliyor...']);
disp('Bu işlem 10-20 dakika sürebilir...');

% Metrik vektörleri
metric_STOI = zeros(tumDosyalar, 1);
metric_SSIM = zeros(tumDosyalar, 1);
metric_SNR  = zeros(tumDosyalar, 1);
metric_PSNR = zeros(tumDosyalar, 1);
metric_MSE  = zeros(tumDosyalar, 1);
metric_RMSE = zeros(tumDosyalar, 1);
metric_MAE  = zeros(tumDosyalar, 1);

h = waitbar(0, 'U-Net V2 Analizi Yapılıyor...');

for i = 1:tumDosyalar
    % 1. Dosya Okuma
    [noisyAudio, info] = read(subset(dsNoisyTest, i));
    [cleanAudio, ~]    = read(subset(dsCleanTest, i));
    
    lenOrig = length(cleanAudio);
    
    % 2. Temizleme (denoise_flexible kullanır)
    denoisedAudio = denoise_flexible(netV2, noisyAudio);
    
    % 3. Boyut Eşitleme
    minLen = min(length(denoisedAudio), lenOrig);
    denoisedAudio = denoisedAudio(1:minLen);
    cleanAudio = cleanAudio(1:minLen);
    
    % --- METRİKLER ---
    fs = 16000;
    
    % STOI
    try
        metric_STOI(i) = stoi(cleanAudio, denoisedAudio, fs);
    catch
        metric_STOI(i) = NaN;
    end
    
    % SNR
    noise_residual = cleanAudio - denoisedAudio;
    signal_power = sum(cleanAudio.^2);
    noise_power = sum(noise_residual.^2) + eps;
    metric_SNR(i) = 10 * log10(signal_power / noise_power);
    
    % Spektrogram Metrikleri
    win = hamming(256, 'periodic');
    S_clean = stft(cleanAudio, 'Window', win, 'OverlapLength', 128, 'FFTLength', 256);
    S_denoised = stft(denoisedAudio, 'Window', win, 'OverlapLength', 128, 'FFTLength', 256);
    
    Img_Clean = log(abs(S_clean) + eps);
    Img_Denoised = log(abs(S_denoised) + eps);
    dr = max(Img_Clean(:)) - min(Img_Clean(:));
    
    metric_SSIM(i) = ssim(Img_Denoised, Img_Clean, 'DynamicRange', dr);
    metric_PSNR(i) = psnr(Img_Denoised, Img_Clean, dr);
    metric_MSE(i)  = immse(Img_Denoised, Img_Clean);
    metric_RMSE(i) = sqrt(metric_MSE(i));
    metric_MAE(i)  = mean(abs(Img_Denoised - Img_Clean), 'all');
    
    if mod(i, 10) == 0
        waitbar(i/tumDosyalar, h, sprintf('U-Net V2: %d / %d', i, tumDosyalar));
    end
end
close(h);

% NaN temizliği
metric_STOI = metric_STOI(~isnan(metric_STOI));

% --- SONUÇ TABLOSU ---
SonucUNetV2 = table(...
    mean(metric_STOI), mean(metric_SSIM), mean(metric_SNR), ...
    mean(metric_PSNR), mean(metric_MSE), mean(metric_RMSE), mean(metric_MAE), ...
    'VariableNames', {'Ort_STOI', 'Ort_SSIM', 'Ort_SNR_dB', ...
                      'Ort_PSNR_dB', 'MSE', 'RMSE', 'MAE'});

disp('══════════════════════════════════════════════════════════');
disp('   U-NET V2 PERFORMANS SONUÇLARI');
disp('══════════════════════════════════════════════════════════');
disp(SonucUNetV2);
disp('══════════════════════════════════════════════════════════');

fprintf('STOI (Anlaşılabilirlik): %% %.2f \n', mean(metric_STOI)*100);
fprintf('SNR (Sinyal Kalitesi):   %.2f dB \n', mean(metric_SNR));
fprintf('SSIM (Benzerlik):        %.4f \n', mean(metric_SSIM));

% --- SONUÇLARI KAYDET ---
save('Sonuc_UNet_v2.mat', 'SonucUNetV2');
disp('>> Sonuçlar "Sonuc_UNet_v2.mat" dosyasına kaydedildi.');

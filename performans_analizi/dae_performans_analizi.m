%% DAE (DÜZ CNN) MODEL PERFORMANS ANALİZİ
% Bu script eğitilmiş 'netDAE' modelini analiz eder.

% --- 1. YOL VE DOSYA AYARLARI ---
addpath('..'); % Bir üst klasördeki fonksiyonları tanı
addpath('../utils');
addpath('../models');

% Model Hafızada Yoksa Yükle
if ~exist('netDAE', 'var')
    disp('>> netDAE hafızada yok. Model aranıyor...');
    if exist('Model_DAE.mat', 'file')
        load('../models/Model_DAE.mat');
    elseif exist('../Model_DAE.mat', 'file') % Üst klasöre bak
        load('../models/Model_DAE.mat');
    else
        error('HATA: Model_DAE.mat bulunamadı! Lütfen dosya konumunu kontrol edin.');
    end
    disp('>> Model_DAE yüklendi.');
end

% Veri Seti Kontrolü
if ~exist('dsNoisyTest', 'var')
    disp('>> Test verisi (dsNoisyTest) bulunamadı. Hazırlanıyor...');
    if exist('veri_hazirlama.m', 'file')
        run('veri_hazirlama.m');
    elseif exist('../veri_hazirlama.m', 'file')
        run('../veri_hazirlama.m');
    else
        error('HATA: veri_hazirlama.m dosyası bulunamadı!');
    end
end

tumDosyalar = length(dsNoisyTest.Files);
disp(['DAE Modeli için ', num2str(tumDosyalar), ' dosya analiz ediliyor...']);

% Metrik Vektörleri
metric_STOI = zeros(tumDosyalar, 1);
metric_SSIM = zeros(tumDosyalar, 1);
metric_SNR  = zeros(tumDosyalar, 1);
metric_PSNR = zeros(tumDosyalar, 1);
metric_MSE  = zeros(tumDosyalar, 1);
metric_RMSE = zeros(tumDosyalar, 1);
metric_MAE  = zeros(tumDosyalar, 1);

h = waitbar(0, 'DAE Analizi Yapılıyor...');

for i = 1:tumDosyalar
    [noisyAudio, ~]    = read(subset(dsNoisyTest, i));
    [cleanAudio, ~]    = read(subset(dsCleanTest, i));
    
    lenOrig = length(cleanAudio);
    
    % Temizleme (Üst klasördeki fonksiyonu kullanır)
    denoisedAudio = denoise_flexible(netDAE, noisyAudio);
    
    minLen = min(length(denoisedAudio), lenOrig);
    denoisedAudio = denoisedAudio(1:minLen);
    cleanAudio = cleanAudio(1:minLen);
    
    % --- Metrikler ---
    fs = 16000;
    try
        metric_STOI(i) = stoi(cleanAudio, denoisedAudio, fs);
    catch
        metric_STOI(i) = NaN;
    end
    
    % SNR
    noise_residual = cleanAudio - denoisedAudio;
    val_snr = 10 * log10(sum(cleanAudio.^2) / (sum(noise_residual.^2) + eps));
    metric_SNR(i) = val_snr;
    
    % Spektrogram Bazlı Metrikler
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
    
    if mod(i, 50) == 0
        waitbar(i/tumDosyalar, h, sprintf('DAE Analiz: %d / %d', i, tumDosyalar));
    end
end
close(h);
metric_STOI = metric_STOI(~isnan(metric_STOI));

% --- SONUÇ TABLOSU (7 METRİK) ---
SonucDAE = table(...
    mean(metric_STOI), mean(metric_SSIM), mean(metric_SNR), ...
    mean(metric_PSNR), mean(metric_MSE), mean(metric_RMSE), mean(metric_MAE), ...
    'VariableNames', {'Ort_STOI', 'Ort_SSIM', 'Ort_SNR_dB', ...
                      'Ort_PSNR_dB', 'MSE', 'RMSE', 'MAE'});

disp('----------------------------------');
disp('DAE (DÜZ CNN) SONUÇLARI');
disp('----------------------------------');
disp(SonucDAE);
disp('----------------------------------');

% --- SONUÇLARI KAYDET ---
save('Sonuc_DAE.mat', 'SonucDAE');
disp('>> DAE sonuçları "Sonuc_DAE.mat" dosyasına kaydedildi.');
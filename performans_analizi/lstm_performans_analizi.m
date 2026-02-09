%% LSTM MODEL PERFORMANS ANALİZİ
% Bu script eğitilmiş 'netLSTM' modelini kullanarak metrikleri hesaplar.

% --- 1. YOL VE DOSYA AYARLARI ---
addpath('..'); % Bir üst klasördeki fonksiyonları tanı
addpath('../utils');
addpath('../models');

% Model Kontrolü ve Yükleme
if ~exist('netLSTM', 'var')
    disp('>> netLSTM hafızada yok. Model aranıyor...');
    if exist('Model_LSTM.mat', 'file')
        load('../models/Model_LSTM.mat');
    elseif exist('../Model_LSTM.mat', 'file')
        load('../models/Model_LSTM.mat');
    else
        error('HATA: Model_LSTM.mat bulunamadı! Lütfen dosya konumunu kontrol edin.');
    end
    disp('>> Model_LSTM yüklendi.');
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

% Test setindeki dosya sayısı
tumDosyalar = length(dsNoisyTest.Files);
disp(['LSTM Modeli için ', num2str(tumDosyalar), ' adet test dosyası analiz ediliyor...']);

% Metrik Vektörleri
metric_STOI = zeros(tumDosyalar, 1);
metric_SSIM = zeros(tumDosyalar, 1);
metric_SNR  = zeros(tumDosyalar, 1);
metric_PSNR = zeros(tumDosyalar, 1);
metric_MSE  = zeros(tumDosyalar, 1);
metric_RMSE = zeros(tumDosyalar, 1);
metric_MAE  = zeros(tumDosyalar, 1);

h = waitbar(0, 'LSTM Analizi Yapılıyor...');

for i = 1:tumDosyalar
    % 1. Dosya Okuma
    [noisyAudio, info] = read(subset(dsNoisyTest, i));
    [cleanAudio, ~]    = read(subset(dsCleanTest, i));
    
    lenOrig = length(cleanAudio);
    
    % 2. LSTM ile Temizleme (Özel fonksiyonu çağırıyoruz - Üst klasörde)
    denoisedAudio = denoise_flexible_lstm(netLSTM, noisyAudio);
    
    % 3. Boyut Eşitleme
    minLen = min(length(denoisedAudio), lenOrig);
    denoisedAudio = denoisedAudio(1:minLen);
    cleanAudio = cleanAudio(1:minLen);
    
    % --- METRİKLER ---
    
    % A) Ses Metrikleri
    fs = 16000;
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
    
    % B) Görüntü (Spektrogram) Metrikleri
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
        waitbar(i/tumDosyalar, h, sprintf('LSTM Analiz: %d / %d', i, tumDosyalar));
    end
end
close(h);

% NaN temizliği
metric_STOI = metric_STOI(~isnan(metric_STOI));

% Tablo Oluşturma
SonucTablosuLSTM = table(...
    mean(metric_STOI), mean(metric_SSIM), mean(metric_SNR), ...
    mean(metric_PSNR), mean(metric_MSE), mean(metric_RMSE), mean(metric_MAE), ...
    'VariableNames', {'Ort_STOI', 'Ort_SSIM', 'Ort_SNR_dB', ...
                      'Ort_PSNR_dB', 'MSE', 'RMSE', 'MAE'});

disp('--------------------------------------------------');
disp('LSTM MODELİ PERFORMANS SONUÇLARI');
disp('--------------------------------------------------');
disp(SonucTablosuLSTM);
disp('--------------------------------------------------');

fprintf('STOI (Anlaşılabilirlik): %% %.2f \n', mean(metric_STOI)*100);
fprintf('SNR (Sinyal Kalitesi):   %.2f dB \n', mean(metric_SNR));

% --- SONUÇLARI KAYDET ---
save('Sonuc_LSTM.mat', 'SonucTablosuLSTM');
disp('>> LSTM sonuçları "Sonuc_LSTM.mat" dosyasına kaydedildi.');
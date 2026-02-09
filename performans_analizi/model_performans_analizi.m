%% MODEL PERFORMANS VE METRİK ANALİZİ 
% Bu script eğitilmiş 'net' modelini kullanarak TÜM test setini analiz eder.

% --- DÜZELTME 1: YOL TANIMLAMA ---
% Dosyayı alt klasöre taşıdığın için, ana klasördeki (bir üstteki)
% 'denoise_flexible.m' ve 'Model.mat' dosyalarına erişim izni veriyoruz.
addpath('..'); 
addpath('../utils');
addpath('../models');

% --- DÜZELTME 2: MODELİ OTOMATİK YÜKLEME ---
% Eğer 'net' hafızada yoksa, diskten yüklemeye çalış
if ~exist('net', 'var')
    disp('>> Model (net) hafızada bulunamadı, Model.mat yükleniyor...');
    if exist('Model.mat', 'file')
        load('../models/Model.mat');
    elseif exist('../Model.mat', 'file') % Bir üst klasöre bak
        load('../models/Model.mat');
    else
        error('HATA: Model.mat dosyası bulunamadı! Lütfen dosya yolunu kontrol edin.');
    end
    disp('>> Model başarıyla yüklendi.');
end

% Eğer dsNoisyTest workspace'te yoksa veri hazırlama scriptini çalıştırın
if ~exist('dsNoisyTest', 'var')
    % Veri hazırlama dosyası da muhtemelen üst klasörde
    if exist('veri_hazirlama.m', 'file') || exist('../veri_hazirlama.m', 'file')
        disp('>> Test verisi (dsNoisyTest) bulunamadı. veri_hazirlama.m çalıştırılıyor...');
        run('veri_hazirlama.m');
    else
        error('Lütfen önce veri_hazirlama.m dosyasını çalıştırın!');
    end
end

% Test setindeki tüm dosyaları alıyoruz
tumDosyalar = length(dsNoisyTest.Files);
disp(['Test setindeki TOPLAM ', num2str(tumDosyalar), ' dosya analiz ediliyor.']);
disp('Bu işlem dosya sayısına göre zaman alabilir (Tahmini: 10-20 dk)...');

% Metrikleri saklayacağımız boş vektörler
metric_STOI = zeros(tumDosyalar, 1);
metric_SSIM = zeros(tumDosyalar, 1);
metric_SNR  = zeros(tumDosyalar, 1);
metric_PSNR = zeros(tumDosyalar, 1);
metric_MSE  = zeros(tumDosyalar, 1);
metric_RMSE = zeros(tumDosyalar, 1);
metric_MAE  = zeros(tumDosyalar, 1);

% İlerleme çubuğu
h = waitbar(0, 'Analiz Başladı...');

for i = 1:tumDosyalar
    % 1. Dosyaları Oku
    [noisyAudio, info] = read(subset(dsNoisyTest, i));
    [cleanAudio, ~]    = read(subset(dsCleanTest, i));
    
    % Orijinal boyutları sakla
    lenOrig = length(cleanAudio);
    
    % 2. Değişken Uzunluklu Temizleme (denoise_flexible kullanıyoruz)
    denoisedAudio = denoise_flexible(net, noisyAudio);
    
    % Boyut Eşitleme (Çok kritik)
    minLen = min(length(denoisedAudio), lenOrig);
    denoisedAudio = denoisedAudio(1:minLen);
    cleanAudio = cleanAudio(1:minLen);
    
    % --- METRİK HESAPLAMALARI ---
    
    % A) SES TABANLI (Audio Domain)
    fs = 16000;
    
    % 1. STOI
    try
        val_stoi = stoi(cleanAudio, denoisedAudio, fs);
    catch
        val_stoi = NaN; % Fonksiyon yoksa hata vermesin
    end
    metric_STOI(i) = val_stoi;
    
    % 2. SNR
    noise_residual = cleanAudio - denoisedAudio;
    signal_power = sum(cleanAudio.^2);
    noise_power = sum(noise_residual.^2) + eps;
    val_snr = 10 * log10(signal_power / noise_power);
    metric_SNR(i) = val_snr;
    
    % B) GÖRÜNTÜ TABANLI (Image Domain)
    win = hamming(256, 'periodic');
    S_clean = stft(cleanAudio, 'Window', win, 'OverlapLength', 128, 'FFTLength', 256);
    S_denoised = stft(denoisedAudio, 'Window', win, 'OverlapLength', 128, 'FFTLength', 256);
    
    Img_Clean = log(abs(S_clean) + eps);
    Img_Denoised = log(abs(S_denoised) + eps);
    
    % Dynamic Range
    dr = max(Img_Clean(:)) - min(Img_Clean(:));
    
    % 3. SSIM
    metric_SSIM(i) = ssim(Img_Denoised, Img_Clean, 'DynamicRange', dr);
    
    % 4. PSNR
    metric_PSNR(i) = psnr(Img_Denoised, Img_Clean, dr);
    
    % 5. MSE
    metric_MSE(i) = immse(Img_Denoised, Img_Clean);
    
    % 6. RMSE
    metric_RMSE(i) = sqrt(metric_MSE(i));
    
    % 7. MAE
    metric_MAE(i) = mean(abs(Img_Denoised - Img_Clean), 'all');
    
    % Her 10 dosyada bir waitbar güncelle
    if mod(i, 10) == 0
        waitbar(i/tumDosyalar, h, sprintf('Analiz ediliyor: %d / %d', i, tumDosyalar));
    end
end
close(h);

% NaN değerleri (varsa) temizle
metric_STOI = metric_STOI(~isnan(metric_STOI));

% --- SONUÇ TABLOSU ---
SonucTablosu = table(...
    mean(metric_STOI), mean(metric_SSIM), mean(metric_SNR), ...
    mean(metric_PSNR), mean(metric_MSE), mean(metric_RMSE), mean(metric_MAE), ...
    'VariableNames', {'Ort_STOI_Basari', 'Ort_SSIM', 'Ort_SNR_dB', ...
                      'Ort_PSNR_dB', 'MSE', 'RMSE', 'MAE'});

disp('--------------------------------------------------');
disp(['ANALİZ TAMAMLANDI! (Toplam ' num2str(tumDosyalar) ' dosya)']);
disp('--------------------------------------------------');
disp(SonucTablosu);
disp('--------------------------------------------------');

fprintf('STOI (Anlaşılabilirlik): %% %.2f \n', mean(metric_STOI)*100);
fprintf('SNR (Sinyal Kalitesi):   %.2f dB \n', mean(metric_SNR));

% --- SONUÇLARI KAYDET ---
save('Sonuc_UNET.mat', 'SonucTablosu');
disp('>> U-Net sonuçları "Sonuc_UNET.mat" dosyasına kaydedildi.');
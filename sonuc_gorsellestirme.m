%% OTOMATİK SONUÇ GÖRSELLEŞTİRME 
% Bu script:
% 1. .mat dosyalarını okur (U-Net, U-Net v2, BiLSTM, DAE).
% 2. Grafikleri çizer.

clc; close all; clear;

% --- 1. DOSYA YOLLARI (Dinamik - her bilgisayarda çalışır) ---
scriptDir = fileparts(mfilename('fullpath'));
resultsDir = fullfile(scriptDir, 'performans_analizi');
saveDir = fullfile(scriptDir, 'figures');

disp('>> Veriler okunuyor...');

% --- 2. VERİLERİ ÇEKME ---
% A) U-Net v1
pathUNET = fullfile(resultsDir, 'Sonuc_UNET.mat');
if exist(pathUNET, 'file'); load(pathUNET, 'SonucTablosu'); vals_UNET = table2array(SonucTablosu); 
else; error('HATA: Sonuc_UNET.mat bulunamadı!'); end

% B) U-Net v2
pathUNETv2 = fullfile(resultsDir, 'Sonuc_UNet_v2.mat');
if exist(pathUNETv2, 'file'); load(pathUNETv2, 'SonucUNetV2'); vals_UNETv2 = table2array(SonucUNetV2);
else; warning('Sonuc_UNet_v2.mat bulunamadı, atlanıyor...'); vals_UNETv2 = []; end

% C) LSTM
pathLSTM = fullfile(resultsDir, 'Sonuc_LSTM.mat');
if exist(pathLSTM, 'file'); load(pathLSTM, 'SonucTablosuLSTM'); vals_LSTM = table2array(SonucTablosuLSTM);
else; error('HATA: Sonuc_LSTM.mat bulunamadı!'); end

% D) DAE
pathDAE = fullfile(resultsDir, 'Sonuc_DAE.mat');
if exist(pathDAE, 'file'); load(pathDAE, 'SonucDAE'); vals_DAE = table2array(SonucDAE);
else; error('HATA: Sonuc_DAE.mat bulunamadı!'); end

disp('>> Tüm veriler yüklendi. Grafikler hazırlanıyor...');

% --- 3. VERİLERİ DÜZENLE ---
if ~isempty(vals_UNETv2)
    ModelNames = {'U-Net', 'U-Net v2', 'BiLSTM', 'DAE'};
    numModels = 4;
else
    ModelNames = {'U-Net', 'BiLSTM', 'DAE'};
    numModels = 3;
end

% Metrik Sırası: 1:STOI, 2:SSIM, 3:SNR, 4:PSNR, 5:MSE, 6:RMSE, 7:MAE

% Ana Metrikler
if numModels == 4
    data_STOI = [vals_UNET(1), vals_UNETv2(1), vals_LSTM(1), vals_DAE(1)] * 100; 
    data_SNR  = [vals_UNET(3), vals_UNETv2(3), vals_LSTM(3), vals_DAE(3)];
else
    data_STOI = [vals_UNET(1), vals_LSTM(1), vals_DAE(1)] * 100; 
    data_SNR  = [vals_UNET(3), vals_LSTM(3), vals_DAE(3)];
end

% Klasör Kontrol
if ~exist(saveDir, 'dir'); mkdir(saveDir); end

%% GRAFİK 1: KRİTİK BAŞARI KARŞILAŞTIRMASI
f1 = figure('Name', 'Kritik Başarı', 'Color', 'white', 'Position', [100, 100, 1100, 550]);

% --- Sol: STOI ---
subplot(1, 2, 1);
b1 = bar(data_STOI, 'FaceColor', 'flat');
if numModels == 4
    b1.CData(1,:) = [0 0.45 0.74];    % Mavi - U-Net
    b1.CData(2,:) = [0.2 0.7 0.3];    % Yeşil - U-Net v2
    b1.CData(3,:) = [0.85 0.33 0.1];  % Turuncu - BiLSTM
    b1.CData(4,:) = [0.5 0.5 0.5];    % Gri - DAE
else
    b1.CData(1,:) = [0 0.45 0.74]; 
    b1.CData(2,:) = [0.85 0.33 0.1]; 
    b1.CData(3,:) = [0.5 0.5 0.5]; 
end

title('Ses Anlaşılabilirliği (STOI %)', 'FontSize', 12, 'FontWeight', 'bold', 'Color', 'k');
xticklabels(ModelNames); ylim([70 90]); grid on; ylabel('Başarı (%)');

xtickangle(25); 
set(gca, 'XColor', 'k', 'YColor', 'k', 'FontSize', 10, 'FontWeight', 'bold');

text(b1.XEndPoints, b1.YEndPoints, string(round(data_STOI,2))+"%", ...
    'HorizontalAlignment','center', 'VerticalAlignment','bottom', ...
    'FontSize', 10, 'FontWeight', 'bold', 'Color', 'black');

% --- Sağ: SNR ---
subplot(1, 2, 2);
b2 = bar(data_SNR, 'FaceColor', 'flat');
if numModels == 4
    b2.CData(1,:) = [0 0.45 0.74];    
    b2.CData(2,:) = [0.2 0.7 0.3];    
    b2.CData(3,:) = [0.85 0.33 0.1];  
    b2.CData(4,:) = [0.5 0.5 0.5];    
else
    b2.CData(1,:) = [0 0.45 0.74]; 
    b2.CData(2,:) = [0.85 0.33 0.1]; 
    b2.CData(3,:) = [0.5 0.5 0.5]; 
end

title('Gürültü Azaltma (SNR dB)', 'FontSize', 12, 'FontWeight', 'bold', 'Color', 'k');
xticklabels(ModelNames); ylim([0 max(data_SNR)+2]); grid on; ylabel('Desibel (dB)');

xtickangle(25);
set(gca, 'XColor', 'k', 'YColor', 'k', 'FontSize', 10, 'FontWeight', 'bold');

text(b2.XEndPoints, b2.YEndPoints, string(round(data_SNR,2))+" dB", ...
    'HorizontalAlignment','center', 'VerticalAlignment','bottom', ...
    'FontSize', 10, 'FontWeight', 'bold', 'Color', 'black');

t = sgtitle('MODEL PERFORMANS KARŞILAŞTIRMASI (Ana Metrikler)', 'FontSize', 14, 'FontWeight', 'bold');
t.Color = 'black'; 

saveas(f1, fullfile(saveDir, '1_Ana_Metrikler_Bar.png'));

%% GRAFİK 2: BÜYÜK ISI HARİTASI (TÜM 7 METRİK)
f2 = figure('Name', 'Tam Detaylı Karne', 'Color', 'white', 'Position', [100, 100, 1400, 550]);

MetricNamesFull = {'STOI (%)', 'SSIM (x100)', 'SNR (dB)', 'PSNR (dB)', 'MSE (Hata)', 'RMSE (Hata)', 'MAE (Hata)'};

% Tüm verileri birleştir
if numModels == 4
    FullDataMatrix = [
        vals_UNET(1)*100, vals_UNET(2)*100, vals_UNET(3), vals_UNET(4), vals_UNET(5), vals_UNET(6), vals_UNET(7);
        vals_UNETv2(1)*100, vals_UNETv2(2)*100, vals_UNETv2(3), vals_UNETv2(4), vals_UNETv2(5), vals_UNETv2(6), vals_UNETv2(7);
        vals_LSTM(1)*100, vals_LSTM(2)*100, vals_LSTM(3), vals_LSTM(4), vals_LSTM(5), vals_LSTM(6), vals_LSTM(7);
        vals_DAE(1)*100,  vals_DAE(2)*100,  vals_DAE(3),  vals_DAE(4),  vals_DAE(5),  vals_DAE(6),  vals_DAE(7);
    ];
else
    FullDataMatrix = [
        vals_UNET(1)*100, vals_UNET(2)*100, vals_UNET(3), vals_UNET(4), vals_UNET(5), vals_UNET(6), vals_UNET(7);
        vals_LSTM(1)*100, vals_LSTM(2)*100, vals_LSTM(3), vals_LSTM(4), vals_LSTM(5), vals_LSTM(6), vals_LSTM(7);
        vals_DAE(1)*100,  vals_DAE(2)*100,  vals_DAE(3),  vals_DAE(4),  vals_DAE(5),  vals_DAE(6),  vals_DAE(7);
    ];
end

h = heatmap(ModelNames, MetricNamesFull, FullDataMatrix');

h.Title = 'TAM DETAYLI MODEL KARNESİ (7 Metrik)';
h.XLabel = 'Modeller';
h.YLabel = 'Metrikler';
h.Colormap = jet; 
h.CellLabelFormat = '%.2f';
h.FontSize = 10;
h.FontColor = 'black';

saveas(f2, fullfile(saveDir, '2_Tam_Detayli_Isi_Haritasi.png'));

disp('---------------------------------------------------------');
disp('>> GRAFİKLER OLUŞTURULDU:');
disp(['>> Model Sayısı: ' num2str(numModels)]);
disp('>> 1. Ana Metrikler Bar Grafiği');
disp('>> 2. Tam Detaylı Isı Haritası');
disp(['>> Kayıt Yeri: ', saveDir]);
disp('---------------------------------------------------------');
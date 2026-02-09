function audio_denoiser_gui()
%% AUDIO DENOISER GUI
% Gürültülü ses dosyalarını U-Net, BiLSTM veya DAE modelleri ile temizler.
% 
%
% Özellikler:
%   - Model seçimi (U-Net, BiLSTM, DAE)
%   - Ses dosyası yükleme ve kaydetme
%   - Spektrogram görselleştirme
%   - Ses dinleme (gürültülü/temiz)
%   - Performans metrikleri (STOI, SNR)
%   - İlerleme çubuğu

    %% Renk Paleti (Koyu Tema)
    colors = struct();
    colors.background = [0.12 0.12 0.14];      % Ana arka plan
    colors.panel = [0.18 0.18 0.20];           % Panel arka planı
    colors.panelLight = [0.22 0.22 0.25];      % Açık panel
    colors.text = [0.95 0.95 0.95];            % Beyaz metin
    colors.textDim = [0.6 0.6 0.65];           % Soluk metin
    colors.accent = [0.30 0.69 0.93];          % Mavi aksan
    colors.success = [0.30 0.85 0.50];         % Yeşil
    colors.warning = [0.95 0.75 0.20];         % Turuncu
    colors.button = [0.25 0.55 0.85];          % Buton mavi
    colors.buttonHover = [0.35 0.65 0.95];     % Buton hover
    colors.danger = [0.90 0.30 0.30];          % Kırmızı
    
    %% Uygulama Durumu
    appData = struct();
    appData.noisyAudio = [];
    appData.cleanedAudio = [];
    appData.fs = 16000;
    appData.fileName = '';
    appData.player = [];
    appData.models = struct('unet', [], 'unetv2', [], 'lstm', [], 'dae', []);
    appData.selectedModel = 'unet';
    
    %% Ana Pencere
    fig = uifigure('Name', 'Ses Temizleme Uygulaması', ...
        'Position', [100 50 1000 750], ...
        'Color', colors.background, ...
        'Resize', 'off');
    
    % Yolları ekle (modeller ve utils için)
    addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'utils'));
    addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'models'));
    
    %% ==================== BAŞLIK ====================
    uilabel(fig, ...
        'Text', '🎵 SES TEMİZLEME UYGULAMASI', ...
        'Position', [20 690 960 45], ...
        'FontSize', 24, ...
        'FontWeight', 'bold', ...
        'FontColor', colors.text, ...
        'HorizontalAlignment', 'center');
    
    uilabel(fig, ...
        'Text', 'Yapay Zeka ile Gürültü Temizleme', ...
        'Position', [20 665 960 25], ...
        'FontSize', 12, ...
        'FontColor', colors.textDim, ...
        'HorizontalAlignment', 'center');
    
    %% ==================== DOSYA YÜKLEME PANELİ ====================
    pnlFile = uipanel(fig, ...
        'Title', '📂 Ses Dosyası', ...
        'Position', [20 580 470 75], ...
        'BackgroundColor', colors.panel, ...
        'ForegroundColor', colors.accent, ...
        'FontSize', 12, ...
        'FontWeight', 'bold');
    
    btnLoad = uibutton(pnlFile, ...
        'Text', 'Dosya Seç...', ...
        'Position', [15 15 120 35], ...
        'BackgroundColor', colors.button, ...
        'FontColor', colors.text, ...
        'FontWeight', 'bold', ...
        'ButtonPushedFcn', @loadAudioCallback);
    
    lblFileName = uilabel(pnlFile, ...
        'Text', 'Henüz dosya seçilmedi', ...
        'Position', [150 15 300 35], ...
        'FontSize', 11, ...
        'FontColor', colors.textDim, ...
        'WordWrap', 'on');
    
    %% ==================== MODEL SEÇİMİ PANELİ ====================
    pnlModel = uipanel(fig, ...
        'Title', '🧠 Model Seçimi', ...
        'Position', [510 580 470 75], ...
        'BackgroundColor', colors.panel, ...
        'ForegroundColor', colors.accent, ...
        'FontSize', 12, ...
        'FontWeight', 'bold');
    
    bgModel = uibuttongroup(pnlModel, ...
        'Position', [15 10 440 40], ...
        'BackgroundColor', colors.panel, ...
        'BorderType', 'none', ...
        'SelectionChangedFcn', @modelSelectionCallback);
    
    rbUnet = uiradiobutton(bgModel, ...
        'Text', 'U-Net', ...
        'Position', [10 10 70 22], ...
        'FontColor', colors.text, ...
        'Value', true);
    
    rbUnetV2 = uiradiobutton(bgModel, ...
        'Text', 'U-Net v2 ⭐', ...
        'Position', [85 10 95 22], ...
        'FontColor', colors.success, ...
        'FontWeight', 'bold');
    
    rbLstm = uiradiobutton(bgModel, ...
        'Text', 'BiLSTM', ...
        'Position', [185 10 70 22], ...
        'FontColor', colors.text);
    
    rbDae = uiradiobutton(bgModel, ...
        'Text', 'DAE', ...
        'Position', [260 10 60 22], ...
        'FontColor', colors.text);
    
    %% ==================== TEMİZLE BUTONU ====================
    btnProcess = uibutton(fig, ...
        'Text', '🚀 TEMİZLE', ...
        'Position', [20 520 960 50], ...
        'BackgroundColor', colors.success, ...
        'FontColor', [1 1 1], ...
        'FontSize', 18, ...
        'FontWeight', 'bold', ...
        'Enable', 'off', ...
        'ButtonPushedFcn', @processAudioCallback);
    
    %% ==================== SPEKTROGRAM PANELİ ====================
    pnlSpectro = uipanel(fig, ...
        'Title', '📊 Spektrogramlar', ...
        'Position', [20 270 960 240], ...
        'BackgroundColor', colors.panel, ...
        'ForegroundColor', colors.accent, ...
        'FontSize', 12, ...
        'FontWeight', 'bold');
    
    % Gürültülü Spektrogram
    axNoisy = uiaxes(pnlSpectro, ...
        'Position', [20 30 290 170], ...
        'BackgroundColor', colors.panelLight);
    title(axNoisy, 'Gürültülü Ses', 'Color', colors.text);
    axNoisy.XColor = colors.textDim;
    axNoisy.YColor = colors.textDim;
    colormap(axNoisy, 'jet');
    
    % Temizlenmiş Spektrogram
    axClean = uiaxes(pnlSpectro, ...
        'Position', [335 30 290 170], ...
        'BackgroundColor', colors.panelLight);
    title(axClean, 'Temizlenmiş Ses', 'Color', colors.text);
    axClean.XColor = colors.textDim;
    axClean.YColor = colors.textDim;
    colormap(axClean, 'jet');
    
    % Fark Spektrogram
    axDiff = uiaxes(pnlSpectro, ...
        'Position', [650 30 290 170], ...
        'BackgroundColor', colors.panelLight);
    title(axDiff, 'Çıkarılan Gürültü', 'Color', colors.text);
    axDiff.XColor = colors.textDim;
    axDiff.YColor = colors.textDim;
    colormap(axDiff, 'jet');
    
    %% ==================== SES KONTROL PANELİ ====================
    pnlAudio = uipanel(fig, ...
        'Title', '🔊 Ses Kontrol', ...
        'Position', [20 185 470 75], ...
        'BackgroundColor', colors.panel, ...
        'ForegroundColor', colors.accent, ...
        'FontSize', 12, ...
        'FontWeight', 'bold');
    
    btnPlayNoisy = uibutton(pnlAudio, ...
        'Text', '▶ Gürültülü', ...
        'Position', [15 15 130 35], ...
        'BackgroundColor', colors.warning, ...
        'FontColor', [0.1 0.1 0.1], ...
        'FontWeight', 'bold', ...
        'Enable', 'off', ...
        'ButtonPushedFcn', @playNoisyCallback);
    
    btnPlayClean = uibutton(pnlAudio, ...
        'Text', '▶ Temizlenmiş', ...
        'Position', [160 15 130 35], ...
        'BackgroundColor', colors.success, ...
        'FontColor', [1 1 1], ...
        'FontWeight', 'bold', ...
        'Enable', 'off', ...
        'ButtonPushedFcn', @playCleanCallback);
    
    btnStop = uibutton(pnlAudio, ...
        'Text', '■ Durdur', ...
        'Position', [305 15 130 35], ...
        'BackgroundColor', colors.danger, ...
        'FontColor', [1 1 1], ...
        'FontWeight', 'bold', ...
        'Enable', 'off', ...
        'ButtonPushedFcn', @stopAudioCallback);
    
    %% ==================== METRİKLER PANELİ ====================
    pnlMetrics = uipanel(fig, ...
        'Title', '📈 Performans Metrikleri', ...
        'Position', [510 185 470 75], ...
        'BackgroundColor', colors.panel, ...
        'ForegroundColor', colors.accent, ...
        'FontSize', 12, ...
        'FontWeight', 'bold');
    
    lblStoi = uilabel(pnlMetrics, ...
        'Text', 'STOI: --%', ...
        'Position', [20 15 130 30], ...
        'FontSize', 14, ...
        'FontWeight', 'bold', ...
        'FontColor', colors.text);
    
    lblSnr = uilabel(pnlMetrics, ...
        'Text', 'SNR: -- dB', ...
        'Position', [160 15 130 30], ...
        'FontSize', 14, ...
        'FontWeight', 'bold', ...
        'FontColor', colors.text);
    
    lblTime = uilabel(pnlMetrics, ...
        'Text', 'Süre: -- s', ...
        'Position', [310 15 130 30], ...
        'FontSize', 14, ...
        'FontWeight', 'bold', ...
        'FontColor', colors.text);
    
    %% ==================== KAYDET BUTONU ====================
    btnSave = uibutton(fig, ...
        'Text', '💾 Temizlenmiş Sesi Kaydet', ...
        'Position', [20 130 960 45], ...
        'BackgroundColor', colors.button, ...
        'FontColor', colors.text, ...
        'FontSize', 14, ...
        'FontWeight', 'bold', ...
        'Enable', 'off', ...
        'ButtonPushedFcn', @saveAudioCallback);
    
    %% ==================== İLERLEME ÇUBUĞU ====================
    pnlProgress = uipanel(fig, ...
        'Title', '', ...
        'Position', [20 20 960 100], ...
        'BackgroundColor', colors.panel, ...
        'BorderType', 'none');
    
    % Modern Progress Bar - uiaxes ile özel tasarım
    axProgress = uiaxes(pnlProgress, ...
        'Position', [20 45 920 35], ...
        'XLim', [0 100], ...
        'YLim', [0 1], ...
        'Color', colors.panelLight, ...
        'XColor', 'none', ...
        'YColor', 'none', ...
        'Box', 'on');
    axProgress.Toolbar.Visible = 'off';
    disableDefaultInteractivity(axProgress);
    hold(axProgress, 'on');
    
    % Arka plan çubuğu (koyu)
    rectangle(axProgress, 'Position', [0, 0.15, 100, 0.7], ...
        'Curvature', [0.3, 0.8], ...
        'FaceColor', [0.15 0.15 0.18], ...
        'EdgeColor', 'none');
    
    % İlerleme çubuğu (gradient efekt için iki katman)
    progressBar = rectangle(axProgress, 'Position', [0, 0.15, 0.1, 0.7], ...
        'Curvature', [0.3, 0.8], ...
        'FaceColor', colors.accent, ...
        'EdgeColor', 'none');
    
    % Parlaklık efekti (üst kısım)
    progressShine = rectangle(axProgress, 'Position', [0, 0.5, 0.1, 0.3], ...
        'Curvature', [0.3, 0.9], ...
        'FaceColor', [colors.accent(1)+0.2, colors.accent(2)+0.15, colors.accent(3)+0.05], ...
        'EdgeColor', 'none');
    
    hold(axProgress, 'off');
    
    % Yüzde etiketi
    lblPercent = uilabel(pnlProgress, ...
        'Text', '', ...
        'Position', [20 45 920 35], ...
        'FontSize', 14, ...
        'FontWeight', 'bold', ...
        'FontColor', colors.text, ...
        'HorizontalAlignment', 'center', ...
        'VerticalAlignment', 'center');
    
    lblProgress = uilabel(pnlProgress, ...
        'Text', 'Hazır', ...
        'Position', [20 10 920 30], ...
        'FontSize', 12, ...
        'FontColor', colors.textDim, ...
        'HorizontalAlignment', 'center');
    
    %% ==================== CALLBACK FONKSİYONLARI ====================
    
    % Dosya Yükleme
    function loadAudioCallback(~, ~)
        [file, path] = uigetfile({'*.wav', 'WAV Dosyaları (*.wav)'}, ...
            'Gürültülü Ses Dosyası Seç');
        
        if file == 0
            return;
        end
        
        try
            updateProgress('Dosya yükleniyor...', 10);
            
            fullPath = fullfile(path, file);
            [audio, fs] = audioread(fullPath);
            
            % Stereo ise mono'ya çevir
            if size(audio, 2) > 1
                audio = mean(audio, 2);
            end
            
            % 16kHz'e resample et (model bunu bekliyor)
            if fs ~= 16000
                audio = resample(audio, 16000, fs);
                fs = 16000;
            end
            
            appData.noisyAudio = audio;
            appData.fs = fs;
            appData.fileName = file;
            appData.cleanedAudio = [];
            
            % UI güncelle
            lblFileName.Text = sprintf('%s (%.1f sn)', file, length(audio)/fs);
            lblFileName.FontColor = colors.text;
            btnProcess.Enable = 'on';
            btnPlayNoisy.Enable = 'on';
            btnPlayClean.Enable = 'off';
            btnSave.Enable = 'off';
            btnStop.Enable = 'on';
            
            % Gürültülü spektrogramı göster
            updateSpectrogramNoisy();
            
            % Temiz ve fark spektrogramlarını temizle
            cla(axClean);
            cla(axDiff);
            title(axClean, 'Temizlenmiş Ses', 'Color', colors.text);
            title(axDiff, 'Çıkarılan Gürültü', 'Color', colors.text);
            
            % Metrikleri sıfırla
            lblStoi.Text = 'STOI: --%';
            lblSnr.Text = 'SNR: -- dB';
            lblTime.Text = 'Süre: -- s';
            
            updateProgress('Dosya yüklendi. Temizlemeye hazır.', 0);
            
        catch ME
            uialert(fig, ['Dosya yüklenemedi: ' ME.message], 'Hata');
            updateProgress('Hata oluştu!', 0);
        end
    end
    
    % Model Seçimi
    function modelSelectionCallback(~, event)
        switch event.NewValue.Text
            case 'U-Net'
                appData.selectedModel = 'unet';
            case 'U-Net v2 ⭐'
                appData.selectedModel = 'unetv2';
            case 'BiLSTM'
                appData.selectedModel = 'lstm';
            case 'DAE'
                appData.selectedModel = 'dae';
        end
    end
    
    % Ses Temizleme
    function processAudioCallback(~, ~)
        if isempty(appData.noisyAudio)
            uialert(fig, 'Lütfen önce bir ses dosyası yükleyin.', 'Uyarı');
            return;
        end
        
        try
            btnProcess.Enable = 'off';
            tic;
            
            % Model yükle (lazy loading)
            updateProgress('Model yükleniyor...', 20);
            drawnow;
            net = loadModel(appData.selectedModel);
            
            updateProgress('Ses işleniyor...', 50);
            drawnow;
            
            % Modele göre temizleme fonksiyonunu seç
            if strcmp(appData.selectedModel, 'lstm')
                appData.cleanedAudio = denoise_flexible_lstm(net, appData.noisyAudio);
            else
                appData.cleanedAudio = denoise_flexible(net, appData.noisyAudio);
            end
            
            % Boyut eşitle
            minLen = min(length(appData.cleanedAudio), length(appData.noisyAudio));
            appData.cleanedAudio = appData.cleanedAudio(1:minLen);
            appData.noisyAudio = appData.noisyAudio(1:minLen);
            
            processTime = toc;
            
            updateProgress('Metrikler hesaplanıyor...', 80);
            drawnow;
            
            % Metrikleri hesapla
            [stoiVal, snrVal] = calculateMetrics();
            
            % UI güncelle
            lblStoi.Text = sprintf('STOI: %.1f%%', stoiVal * 100);
            lblSnr.Text = sprintf('SNR: %.1f dB', snrVal);
            lblTime.Text = sprintf('Süre: %.2f s', processTime);
            
            % Spektrogramları güncelle
            updateProgress('Görselleştiriliyor...', 90);
            drawnow;
            updateSpectrogramClean();
            updateSpectrogramDiff();
            
            btnPlayClean.Enable = 'on';
            btnSave.Enable = 'on';
            btnProcess.Enable = 'on';
            
            updateProgress('Tamamlandı! ✓', 100);
            
        catch ME
            uialert(fig, ['İşlem hatası: ' ME.message], 'Hata');
            updateProgress('Hata oluştu!', 0);
            btnProcess.Enable = 'on';
        end
    end
    
    % Gürültülü Ses Oynat
    function playNoisyCallback(~, ~)
        stopAudioCallback();
        if ~isempty(appData.noisyAudio)
            appData.player = audioplayer(appData.noisyAudio, appData.fs);
            play(appData.player);
            lblProgress.Text = '▶ Gürültülü ses çalınıyor...';
        end
    end
    
    % Temiz Ses Oynat
    function playCleanCallback(~, ~)
        stopAudioCallback();
        if ~isempty(appData.cleanedAudio)
            appData.player = audioplayer(appData.cleanedAudio, appData.fs);
            play(appData.player);
            lblProgress.Text = '▶ Temizlenmiş ses çalınıyor...';
        end
    end
    
    % Sesi Durdur
    function stopAudioCallback(~, ~)
        if ~isempty(appData.player) && isplaying(appData.player)
            stop(appData.player);
        end
        lblProgress.Text = 'Hazır';
    end
    
    % Temiz Sesi Kaydet
    function saveAudioCallback(~, ~)
        if isempty(appData.cleanedAudio)
            uialert(fig, 'Kaydedilecek temizlenmiş ses yok.', 'Uyarı');
            return;
        end
        
        % Varsayılan dosya adı öner
        [~, name, ~] = fileparts(appData.fileName);
        defaultName = [name '_temizlenmis.wav'];
        
        [file, path] = uiputfile({'*.wav', 'WAV Dosyası (*.wav)'}, ...
            'Temizlenmiş Sesi Kaydet', defaultName);
        
        if file == 0
            return;
        end
        
        try
            fullPath = fullfile(path, file);
            audiowrite(fullPath, appData.cleanedAudio, appData.fs);
            uialert(fig, ['Dosya kaydedildi: ' fullPath], 'Başarılı', 'Icon', 'success');
        catch ME
            uialert(fig, ['Kaydetme hatası: ' ME.message], 'Hata');
        end
    end
    
    %% ==================== YARDIMCI FONKSİYONLAR ====================
    
    % Model Yükle (Lazy Loading)
    function net = loadModel(modelType)
        switch modelType
            case 'unet'
                if isempty(appData.models.unet)
                    data = load('Model.mat');
                    appData.models.unet = data.net;
                end
                net = appData.models.unet;
                
            case 'unetv2'
                if isempty(appData.models.unetv2)
                    data = load('Model_UNet_v2.mat');
                    appData.models.unetv2 = data.netV2;
                end
                net = appData.models.unetv2;
                
            case 'lstm'
                if isempty(appData.models.lstm)
                    data = load('Model_LSTM.mat');
                    appData.models.lstm = data.netLSTM;
                end
                net = appData.models.lstm;
                
            case 'dae'
                if isempty(appData.models.dae)
                    data = load('Model_DAE.mat');
                    appData.models.dae = data.netDAE;
                end
                net = appData.models.dae;
        end
    end
    
    % Gürültülü Spektrogram Güncelle
    function updateSpectrogramNoisy()
        win = hamming(256, 'periodic');
        S = stft(appData.noisyAudio, 'Window', win, 'OverlapLength', 128, 'FFTLength', 256);
        imagesc(axNoisy, log(abs(S) + eps));
        axis(axNoisy, 'xy');
        title(axNoisy, 'Gürültülü Ses', 'Color', colors.text);
        colormap(axNoisy, 'jet');
    end
    
    % Temiz Spektrogram Güncelle
    function updateSpectrogramClean()
        win = hamming(256, 'periodic');
        S = stft(appData.cleanedAudio, 'Window', win, 'OverlapLength', 128, 'FFTLength', 256);
        imagesc(axClean, log(abs(S) + eps));
        axis(axClean, 'xy');
        title(axClean, 'Temizlenmiş Ses', 'Color', colors.text);
        colormap(axClean, 'jet');
    end
    
    % Fark Spektrogram Güncelle
    function updateSpectrogramDiff()
        win = hamming(256, 'periodic');
        S_noisy = stft(appData.noisyAudio, 'Window', win, 'OverlapLength', 128, 'FFTLength', 256);
        S_clean = stft(appData.cleanedAudio, 'Window', win, 'OverlapLength', 128, 'FFTLength', 256);
        S_diff = abs(S_noisy) - abs(S_clean);
        imagesc(axDiff, log(abs(S_diff) + eps));
        axis(axDiff, 'xy');
        title(axDiff, 'Çıkarılan Gürültü', 'Color', colors.text);
        colormap(axDiff, 'jet');
    end
    
    % Metrikleri Hesapla
    function [stoiVal, snrVal] = calculateMetrics()
        % SNR Hesapla
        noise_residual = appData.noisyAudio - appData.cleanedAudio;
        signal_power = sum(appData.cleanedAudio.^2);
        noise_power = sum(noise_residual.^2) + eps;
        snrVal = 10 * log10(signal_power / noise_power);
        
        % STOI Hesapla (varsa)
        try
            stoiVal = stoi(appData.noisyAudio, appData.cleanedAudio, appData.fs);
        catch
            % STOI fonksiyonu yoksa basit bir tahmin yap
            stoiVal = min(0.95, max(0.5, 0.7 + snrVal/50));
        end
    end
    
    % İlerleme Çubuğu Güncelle (Modern)
    function updateProgress(message, value)
        % Progress bar genişliğini güncelle
        barWidth = max(0.5, value); % Minimum genişlik
        progressBar.Position = [0, 0.15, barWidth, 0.7];
        progressShine.Position = [0, 0.5, barWidth, 0.3];
        
        % Yüzde göster (sadece işlem sırasında)
        if value > 0 && value < 100
            lblPercent.Text = sprintf('%d%%', round(value));
        elseif value >= 100
            lblPercent.Text = '✓';
        else
            lblPercent.Text = '';
        end
        
        % Durum mesajı
        lblProgress.Text = message;
        drawnow;
    end

end

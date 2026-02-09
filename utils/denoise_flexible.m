function cleanAudio = denoise_flexible(net, noisyAudio)
    % DENOISE_FLEXIBLE: Değişken uzunluktaki sesi parçalayarak temizler.
    % Model sadece 1 saniyelik (16000 örnek) sabit giriş kabul ettiği için,
    % uzun sesleri 1 saniyelik pencerelere böleriz (Sliding Window).
    
    fs = 16000;
    segmentLen = 16000; % Modelin eğitim boyutu (1 saniye)
    totalSamples = length(noisyAudio);
    
    % Eğer ses 1 saniyeden kısaysa, padding yapıp gönder
    if totalSamples < segmentLen
        padAmount = segmentLen - totalSamples;
        paddedIn = [noisyAudio; zeros(padAmount, 1)];
        processed = process_single_frame(net, paddedIn);
        cleanAudio = processed(1:totalSamples);
        return;
    end
    
    % Ses uzunsa parçalara böl
    numSegments = ceil(totalSamples / segmentLen);
    cleanAudio = zeros(totalSamples, 1);
    
    for k = 1:numSegments
        % Parçanın başlangıç ve bitiş indeksleri
        startIdx = (k-1) * segmentLen + 1;
        endIdx = min(k * segmentLen, totalSamples);
        
        % Parçayı al
        segment = noisyAudio(startIdx:endIdx);
        
        % Eğer son parça 1 saniyeden kısaysa padding yap
        currentLen = length(segment);
        if currentLen < segmentLen
            padAmount = segmentLen - currentLen;
            segment = [segment; zeros(padAmount, 1)];
        end
        
        % Modeli çalıştır (Yardımcı fonksiyon aşağıda)
        processed = process_single_frame(net, segment);
        
        % Padding'i geri çıkar ve ana diziye yerleştir
        cleanAudio(startIdx:endIdx) = processed(1:currentLen);
    end
end

function audioOut = process_single_frame(net, audioIn)
    % Tek bir 1 saniyelik parçayı modele sokup çıkaran çekirdek fonksiyon
    
    % 1. STFT ve Log Genlik
    win = hamming(256, 'periodic');
    overlap = 128;
    nfft = 256;
    
    S_noisy = stft(audioIn, 'Window', win, 'OverlapLength', overlap, 'FFTLength', nfft);
    S_mag = log(abs(S_noisy) + eps);
    Phase = angle(S_noisy);
    
    % 2. Model Giriş Formatı (H x W x C x Batch)
    X = reshape(S_mag, [256, 124, 1, 1]);
    
    % 3. Tahmin
    Y = predict(net, X);
    
    % 4. ISTFT (Geri Dönüşüm)
    S_pred = exp(Y) .* exp(1j * Phase);
    audioOut = istft(S_pred, 'Window', win, 'OverlapLength', overlap, 'FFTLength', nfft);
    
    % Real kısım (Sanal sayı hatasını önlemek için)
    audioOut = real(audioOut);
end
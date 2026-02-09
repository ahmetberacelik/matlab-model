function cleanAudio = denoise_flexible_lstm(netLSTM, noisyAudio)
    % LSTM modeli için esnek süre temizleme fonksiyonu
    
    fs = 16000;
    segmentLen = 16000; % 1 saniye
    totalSamples = length(noisyAudio);
    
    % 1 saniyeden kısaysa padding
    if totalSamples < segmentLen
        padAmount = segmentLen - totalSamples;
        paddedIn = [noisyAudio; zeros(padAmount, 1)];
        processed = process_frame_lstm(netLSTM, paddedIn);
        cleanAudio = processed(1:totalSamples);
        return;
    end
    
    % Parçala - Yönet
    numSegments = ceil(totalSamples / segmentLen);
    cleanAudio = zeros(totalSamples, 1);
    
    for k = 1:numSegments
        startIdx = (k-1) * segmentLen + 1;
        endIdx = min(k * segmentLen, totalSamples);
        
        segment = noisyAudio(startIdx:endIdx);
        
        currentLen = length(segment);
        if currentLen < segmentLen
            padAmount = segmentLen - currentLen;
            segment = [segment; zeros(padAmount, 1)];
        end
        
        processed = process_frame_lstm(netLSTM, segment);
        cleanAudio(startIdx:endIdx) = processed(1:currentLen);
    end
end

function audioOut = process_frame_lstm(netLSTM, audioIn)
    win = hamming(256, 'periodic');
    overlap = 128;
    nfft = 256;
    
    % STFT
    S_noisy = stft(audioIn, 'Window', win, 'OverlapLength', overlap, 'FFTLength', nfft);
    S_mag = log(abs(S_noisy) + eps);
    Phase = angle(S_noisy);
    
    % LSTM Girişi: [129 x Zaman] (Reshape YOK)
    X = S_mag; 
    
    % Tahmin
    Y = predict(netLSTM, X);
    
    % Geri Dönüşüm
    S_pred = exp(Y) .* exp(1j * Phase);
    audioOut = istft(S_pred, 'Window', win, 'OverlapLength', overlap, 'FFTLength', nfft);
    audioOut = real(audioOut);
end
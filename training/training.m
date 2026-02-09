%% AŞAMA 5: EĞİTİM AYARLARI VE BAŞLATMA

% Eğer önceki adımlardan dsTrain ve lgraph workspace'te duruyorsa direkt çalışır.
% Durmuyorsa önceki scriptleri sırayla çalıştırman gerekir.

disp('Eğitim ayarları yapılıyor...');

options = trainingOptions('adam', ...
    'MaxEpochs', 10, ...                 % Tüm verinin üzerinden kaç kez geçilecek
    'MiniBatchSize', 32, ...            % Ekran kartına aynı anda kaç dosya atılacak
    'InitialLearnRate', 1e-3, ...       % Öğrenme hızı
    'Shuffle', 'every-epoch', ...       % Her turda veriyi karıştır
    'Plots', 'training-progress', ...   % Canlı grafik penceresi aç
    'ValidationData', dsTest, ...       % Test verisiyle ara sıra kontrol et
    'ValidationFrequency', 50, ...      % Her 50 adımda bir test et
    'Verbose', false, ...
    'ExecutionEnvironment', 'auto');    % GPU varsa kullan

disp('Eğitim BAŞLIYOR... Grafik penceresini takip et.');

% --- VE START VERİYORUZ ---
[net, info] = trainNetwork(dsTrain, lgraph, options);

disp('Eğitim Tamamlandı!');

% Modeli bilgisayara kaydedelim
save('../models/Model.mat', 'net');
disp('Model "models/Model.mat" olarak kaydedildi.');
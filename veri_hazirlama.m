%% AŞAMA 1: Veri Yollarını Tanımlama ve Datastore Oluşturma
% Scriptin bulunduğu klasörü dinamik olarak al (başka bilgisayarlarda da çalışır)
scriptDir = fileparts(mfilename('fullpath'));
temizSesYolu = fullfile(scriptDir, 'dataset', 'Copy of clean_trainset_wav');
gurultuluSesYolu = fullfile(scriptDir, 'dataset', 'Copy of noisy_trainset_wav');

% Datastore nesnelerini oluşturuyoruz (Dosya listesini hafızaya alır)
dsClean = audioDatastore(temizSesYolu);
dsNoisy = audioDatastore(gurultuluSesYolu);

% Toplam dosya sayısını kontrol ediyoruz
numFiles = length(dsClean.Files);
disp(['Toplam Dosya Sayısı: ' num2str(numFiles)]);

%% AŞAMA 2: Veriyi Eğitim (%80) ve Test (%20) Olarak Ayırma
% Tekrarlanabilir sonuçlar için rastgelelik çekirdeğini sabitliyoruz
rng(123); 

% Rastgele indeksler üretiyoruz (Karıştırma işlemi)
shuffledIndices = randperm(numFiles);

% %80 ayrım noktasını belirliyoruz
splitPoint = floor(0.8 * numFiles);

% İndeksleri ayırıyoruz
trainIdx = shuffledIndices(1:splitPoint);
testIdx = shuffledIndices(splitPoint+1:end);

% Datastore'ları alt kümelere bölüyoruz
% Eğitim Seti
dsCleanTrain = subset(dsClean, trainIdx);
dsNoisyTrain = subset(dsNoisy, trainIdx);

% Test Seti
dsCleanTest = subset(dsClean, testIdx);
dsNoisyTest = subset(dsNoisy, testIdx);

disp(['Eğitim Seti: ' num2str(length(dsCleanTrain.Files)) ' adet']);
disp(['Test Seti:   ' num2str(length(dsCleanTest.Files)) ' adet']);

%% AŞAMA 3: Veri Birleştirme ve Dönüştürme (Pipeline Kurulumu)
% Temiz ve Gürültülü veriyi tek bir akışta birleştiriyoruz
dsTrainCombined = combine(dsNoisyTrain, dsCleanTrain);
dsTestCombined = combine(dsNoisyTest, dsCleanTest);

% Dönüştürme fonksiyonunu veri akışına bağlıyoruz
% Veriler okunurken aşağıda tanımlı 'preprocessData' fonksiyonundan geçecek
dsTrain = transform(dsTrainCombined, @(data) preprocessData(data));
dsTest = transform(dsTestCombined, @(data) preprocessData(data));

disp('Veri hazırlığı tamamlandı. Model giriş boyutları kontrol ediliyor...');

% İşlemin doğruluğunu test etmek için bir adet veriyi ön izliyoruz
data = preview(dsTrain);

% Çıktı boyutlarını ekrana yazdırıyoruz (Beklenen: 128 x 129 x 1 vb.)
disp(['Gürültülü Ses (Giriş) Boyutu: ', num2str(size(data{1}))]);
disp(['Temiz Ses (Hedef) Boyutu:    ', num2str(size(data{2}))]);


%% --- YARDIMCI FONKSİYON: Ön İşleme ---
% Bu fonksiyon her bir ses dosyası için anlık olarak çalışır
function out = preprocessData(data)
    % Giriş verisini al
    noisyAudio = data{1};
    cleanAudio = data{2};
    
    fs = 16000; % Hedef örnekleme hızı
    
    % --- ADIM 1: Boyut Sabitleme (Random Crop / Padding) ---
    targetLen = fs * 1; % Hedef süre: 1 saniye
    currentLen = length(noisyAudio);
    
    if currentLen >= targetLen
        % Ses uzunsa rastgele bir yerinden kırp
        startIdx = randi(currentLen - targetLen + 1);
        idx = startIdx : (startIdx + targetLen - 1);
        xRaw = noisyAudio(idx);
        yRaw = cleanAudio(idx);
    else
        % Ses kısaysa sonuna sıfır ekleyerek uzat
        pad = zeros(targetLen - currentLen, 1);
        xRaw = [noisyAudio; pad];
        yRaw = [cleanAudio; pad];
    end
    
    % --- ADIM 2: STFT (Spektrogram Dönüşümü) ---
    win = hamming(256, 'periodic');
    overlap = 128;
    nfft = 256;
    
    S_noisy = stft(xRaw, 'Window', win, 'OverlapLength', overlap, 'FFTLength', nfft);
    S_clean = stft(yRaw, 'Window', win, 'OverlapLength', overlap, 'FFTLength', nfft);
    
    % --- ADIM 3: Genlik ve Logaritma ---
    % Sadece genlik (magnitude) alınıp logaritması hesaplanır
    X_mag = log(abs(S_noisy) + eps);
    Y_mag = log(abs(S_clean) + eps);
    
    % --- ADIM 4: Derin Öğrenme İçin Boyutlandırma ---
    % Format: [Yükseklik x Genişlik x Kanal]
    X = reshape(X_mag, [size(X_mag,1), size(X_mag,2), 1]);
    Y = reshape(Y_mag, [size(Y_mag,1), size(Y_mag,2), 1]);
    
    % Çıktıyı hücre (cell) formatında paketle
    out = {X, Y};
end
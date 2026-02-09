% 1. Test setinden rastgele bir dosya seçelim
dataSample = preview(dsTest); % Bir paket al
noisyInput = dataSample{1};   % Gürültülü resim
cleanTarget = dataSample{2};  % Temiz resim (Referans)

% 2. Modelden Tahmin İste (Predict)
% Model bize "Temizlenmiş Resim" (Genlik) verecek
predictedImg = predict(net, noisyInput);

% 3. Resmi Sese Çevirme (ISTFT) işlemi
% Not: Model sadece genliği (Magnitude) öğrendi.
% Sesi geri oluşturmak için gürültülü sesin Faz (Phase) bilgisini ödünç alacağız.
% Bu, ses restorasyonunda standart yöntemdir.

% (Burada basit bir görselleştirme yapıyoruz)
figure;
subplot(1,3,1); imagesc(noisyInput(:,:,1)); title('Gürültülü Girdi'); axis xy;
subplot(1,3,2); imagesc(predictedImg(:,:,1)); title('Yapay Zeka Temizliği'); axis xy;
subplot(1,3,3); imagesc(cleanTarget(:,:,1)); title('Gerçek Temiz Ses'); axis xy;
colormap jet;

% Grafiği kaydet
saveas(gcf, 'figures/Model_Temizleme_Sonucu.png');
disp('Grafik "figures/Model_Temizleme_Sonucu.png" olarak kaydedildi.');

# 🎵 Yapay Zeka ile Ses Gürültü Temizleme

Gürültülü ses dosyalarından gürültüyü temizleyen derin öğrenme tabanlı bir MATLAB uygulaması.

---

## 📚 Proje Bilgileri

| | |
|---|---|
| **Üniversite** | Recep Tayyip Erdoğan Üniversitesi |
| **Ders** | MATLAB Programlama |
| **Dönem** | 2025-2026 Güz |

### 👥 Proje Ekibi

- **Ahmet Bera Çelik**
- **İrem Acınan**
- **Yağız Emre Özbilge**

---

## 📖 Kullanım Kılavuzu

### Proje Ne Yapar?

Bu proje, gürültü içeren ses dosyalarını yapay zeka modelleri kullanarak temizler. Kullanıcı dostu bir arayüz (GUI) ile:

- Gürültülü ses dosyası yükleyebilir
- 4 farklı yapay zeka modelinden birini seçebilir
- Temizlenmiş sesi dinleyebilir ve kaydedebilir
- Performans metriklerini görebilir

### 🖥️ GUI (Grafiksel Arayüz) Kullanımı

![GUI Arayüzü](figures/GUI.png)

**GUI'yi başlatmak için:** `gui` klasöründeki `audio_denoiser_gui.m` dosyasını MATLAB'da çalıştırın.

**Adım adım kullanım:**

1. **Dosya Seç** butonuna tıklayın ve gürültülü bir `.wav` dosyası seçin
2. **Model Seçimi** bölümünden kullanmak istediğiniz modeli seçin:
   - `U-Net` - Temel model
   - `U-Net v2 ⭐` - Gelişmiş model (önerilen)
   - `BiLSTM` - Sıralı veri için
   - `DAE` - Basit autoencoder
3. **TEMİZLE** butonuna tıklayın
4. İşlem tamamlandığında:
   - Spektrogramları inceleyin
   - "Gürültülü" ve "Temizlenmiş" butonları ile sesleri dinleyin
   - Metrikleri kontrol edin (STOI, SNR, Süre)
5. **Temizlenmiş Sesi Kaydet** butonu ile sonucu kaydedin

---

## ⚙️ Kurulum ve Gereksinimler

### MATLAB Versiyonu

- **MATLAB R2020b** veya üzeri

### Gerekli Toolbox'lar

| Toolbox | Kullanım Amacı |
|---------|----------------|
| **Deep Learning Toolbox** | Model eğitimi ve çıkarımı |
| **Signal Processing Toolbox** | STFT, ses işleme |
| **Audio Toolbox** | Ses okuma/yazma, STOI hesaplama |
| **Image Processing Toolbox** | SSIM, PSNR hesaplama |

### Veri Seti

Proje, Kaggle'dan alınan gürültü azaltma veri setini kullanmaktadır:

🔗 **[Noise Reduction Dataset - Kaggle](https://www.kaggle.com/datasets/pankajsomkuwar/noise-reduction)**

Veri seti içeriği:
- ~11.500 temiz ses dosyası
- ~11.500 gürültülü ses dosyası
- 16 kHz örnekleme hızı
- WAV formatı

### Kurulum Adımları

1. Projeyi bilgisayarınıza indirin
2. Veri setini Kaggle'dan indirip `dataset/` klasörüne çıkarın
3. MATLAB'ı açın ve proje klasörüne gidin
4. GUI'yi başlatmak için `gui/audio_denoiser_gui.m` dosyasını çalıştırın

---

## 🏋️ Model Eğitimi

Projedeki modelleri sıfırdan eğitmek için aşağıdaki adımları izleyin:

### 1. Veri Hazırlığı

Model eğitimi için veri setini indirmiş ve dataset klasörünün içerisine çıkarmış olmanız gerekmektedir.

Ana klasördeki `veri_hazirlama.m` dosyasını MATLAB'da çalıştırın.

Bu script:
- Temiz ve gürültülü ses dosyalarını yükler
- %80 eğitim, %20 test olarak böler
- STFT dönüşümü ile spektrogramlara çevirir

### 2. Model Mimarisini Oluşturma (U-Net için)

Ana klasördeki `model_mimari_tasarimi.m` dosyasını çalıştırın.

### 3. Eğitimi Başlatma

Aşağıdaki tabloda her model için çalıştırılması gereken dosyalar verilmiştir:

| Model | Dosya Yolu |
|-------|------------|
| U-Net | `training/training.m` |
| U-Net v2 | `training/unet_v2_training.m` |
| BiLSTM | `training/lstm_training.m` |
| DAE | `training/dae_training.m` |

Eğitim tamamlandığında model `models/` klasörüne otomatik kaydedilir.

---

## 🧪 Model Test Etme

### Performans Analizi (Tüm Test Seti)

Tüm test seti üzerinde kapsamlı performans analizi yapmak için `performans_analizi/` klasöründeki ilgili dosyayı çalıştırın:

| Model | Dosya |
|-------|-------|
| U-Net | `performans_analizi/model_performans_analizi.m` |
| U-Net v2 | `performans_analizi/unet_v2_performans_analizi.m` |
| BiLSTM | `performans_analizi/lstm_performans_analizi.m` |
| DAE | `performans_analizi/dae_performans_analizi.m` |

### Gerçek Dünya Testi (Tek Dosya)

Rastgele bir test dosyası üzerinde hızlı test yapmak için `real_world_tests/` klasöründeki ilgili dosyayı çalıştırın:

| Model | Dosya |
|-------|-------|
| U-Net | `real_world_tests/real_world_test.m` |
| U-Net v2 | `real_world_tests/real_world_test_unet_v2.m` |
| BiLSTM | `real_world_tests/real_world_test_lstm.m` |
| DAE | `real_world_tests/real_world_test_dae.m` |

Bu testler:
- Rastgele bir test dosyası seçer
- Modelle temizler
- Sonuçları `.wav` olarak kaydeder
- Sesleri çalar

---

## 📁 Proje Yapısı

```
matlab model/
│
├── 📄 veri_hazirlama.m           # Veri ön işleme
├── 📄 model_mimari_tasarimi.m    # U-Net mimari tasarımı
├── 📄 model_temizleme_grafigi.m  # Sonuç görselleştirme
├── 📄 sonuc_gorsellestirme.m     # Karşılaştırma grafikleri
│
├── 📂 training/                  # Eğitim scriptleri
│   ├── training.m                # U-Net eğitimi
│   ├── unet_v2_training.m        # U-Net v2 eğitimi
│   ├── lstm_training.m           # BiLSTM eğitimi
│   └── dae_training.m            # DAE eğitimi
│
├── 📂 models/                    # Eğitilmiş modeller
│   ├── Model.mat                 # U-Net (~220 KB)
│   ├── Model_UNet_v2.mat         # U-Net v2 (~5 MB)
│   ├── Model_LSTM.mat            # BiLSTM (~10 MB)
│   └── Model_DAE.mat             # DAE (~177 KB)
│
├── 📂 utils/                     # Yardımcı fonksiyonlar
│   ├── denoise_flexible.m        # U-Net/DAE temizleme
│   └── denoise_flexible_lstm.m   # LSTM temizleme
│
├── 📂 gui/                       # Grafiksel arayüz
│   └── audio_denoiser_gui.m      # Ana GUI dosyası
│
├── 📂 performans_analizi/        # Test scriptleri
│   ├── model_performans_analizi.m
│   ├── unet_v2_performans_analizi.m
│   ├── lstm_performans_analizi.m
│   └── dae_performans_analizi.m
│
├── 📂 real_world_tests/          # Gerçek dünya testleri
│   ├── real_world_test.m
│   ├── real_world_test_unet_v2.m
│   ├── real_world_test_lstm.m
│   └── real_world_test_dae.m
│
├── 📂 figures/                   # Grafikler ve görseller
│   ├── GUI.png
│   ├── 1_Ana_Metrikler_Bar.png
│   └── 2_Tam_Detayli_Isi_Haritasi.png
│
└── 📂 dataset/                   # Veri seti (~11.500 dosya)
    ├── Copy of clean_trainset_wav/
    └── Copy of noisy_trainset_wav/
```

---

## 📊 Model Karşılaştırması

### Performans Sonuçları

| Model | STOI (%) | SSIM | SNR (dB) | PSNR (dB) |
|-------|----------|------|----------|-----------|
| U-Net | 78.76 | 0.466 | 7.12 | 20.72 |
| **U-Net v2** | **81.84** | **0.525** | 5.55 | **21.39** |
| BiLSTM | 77.50 | 0.450 | 6.80 | 19.80 |
| DAE | 75.20 | 0.420 | 5.50 | 18.50 |

### Metrik Açıklamaları

- **STOI**: Konuşma anlaşılabilirliği (0-1, yüksek = iyi)
- **SSIM**: Spektrogram benzerliği (0-1, yüksek = iyi)
- **SNR**: Sinyal/gürültü oranı (dB, yüksek = iyi)
- **PSNR**: Tepe sinyal/gürültü oranı (dB, yüksek = iyi)

### Karşılaştırma Grafikleri

![Ana Metrikler](figures/1_Ana_Metrikler_Bar.png)

![Detaylı Karşılaştırma](figures/2_Tam_Detayli_Isi_Haritasi.png)

---

## 🏆 Sonuç ve Değerlendirme

### En İyi Model: U-Net v2 ⭐

4 farklı model arasında **U-Net v2** en iyi performansı göstermiştir:

- ✅ En yüksek STOI (%81.84) - Konuşma en iyi anlaşılır
- ✅ En yüksek SSIM (0.525) - Spektrogram en benzer
- ✅ En yüksek PSNR (21.39 dB) - En az hata

### Genel Değerlendirme

| Kriter | Sonuç |
|--------|-------|
| Gürültü temizleme | ✅ Başarılı |
| Konuşma anlaşılabilirliği | ✅ %80+ |
| Gerçek zamanlı kullanım | ✅ GUI ile mümkün |
| Model çeşitliliği | ✅ 4 farklı mimari |

Proje, ses gürültü temizleme problemine derin öğrenme yaklaşımı ile etkili bir çözüm sunmaktadır.

---

*Bu proje Recep Tayyip Erdoğan Üniversitesi MATLAB Programlama dersi kapsamında geliştirilmiştir.*

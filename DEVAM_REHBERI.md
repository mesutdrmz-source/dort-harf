# Dört Harf: Kelime Zinciri — Devam Rehberi

Bu proje **Faz 1**, **Faz 2**, **Faz 3**, **Sıcak & Klasik Ahşap Görsel Yenileme** ve **Faz 4 (Ses/Rütbe Cilası, İkon/Splash, Yasal Metinler, Hesap Silme, Mağaza & Deploy Hazırlığı)** tamamlanmış, tüm sunucu (`7/7`) ve Flutter (`10/10`) testleri ile `flutter analyze` (`0` hata) geçmiş durumdadır.

---

## 1. Başka Bilgisayarda İlk Kurulum (2 Dakika)

ZIP dosyasını bir klasöre açtıktan sonra terminalde sırasıyla şu komutları çalıştır:

### Flutter Bağımlılıkları
```powershell
cd dort_harf
flutter pub get
```

### Online Oyun Sunucusu (Node.js)
```powershell
cd dort_harf\server
npm.cmd install
npm.cmd run build
```

---

## 2. Projeyi Çalıştırma

* **1. Terminal — Online Sunucu (port 3001):**
  ```powershell
  cd dort_harf\server
  npm.cmd start
  ```
* **2. Terminal — Flutter Uygulaması (Tarayıcı — sabit port):**
  ```powershell
  cd dort_harf
  flutter run -d web-server --web-port 8080 --web-hostname localhost
  ```
  Ardından tarayıcıda http://localhost:8080 adresini aç *(veya doğrudan `flutter run -d chrome` kullan)*.

---

## 3. Antigravity ile Kaldığımız Yerden Devam Etme

İş yerinde veya evde Antigravity'de bu `dort_harf` klasörünü **Workspace** olarak aç ve şu mesajı yazman yeterli:

> *"DEVAM_REHBERI.md ve docs/ klasöründeki dokümanları oku. Faz 1, Faz 2, Faz 3 ve ahşap görsel yenileme tamamlandı; şimdi Faz 4 (ses/haptic cilası, uygulama ikonu, mağaza ekran görüntüleri, gizlilik metinleri ve Android/iOS yayın hazırlığı) ile devam edelim."*

---

## 4. Kesinleşen Proje Özeti (Hızlı Hafıza)
* **Mağaza Adı:** `Dört Harf: Kelime Zinciri` (İkon adı: `Dört Harf`)
* **Hedef Platform:** iOS + Android (Flutter + Node.js/Socket.io + Supabase)
* **Görsel Kimlik:** **Sıcak & Klasik Ahşap** — tüm doku ve illüstrasyonlar `assets/images/` içinde gerçek optimize JPEG olarak gömülü (ceviz masa, parşömen kağıt, meşe taşlar, 6 avatar madalyonu, 4 mod görseli, 4 Akçe paketi + sikke, zafer/süre doldu armaları; vektör çizim yok).
* **4 Alt Sekme:** `Oyna` | `Sıralama` *(Top-3 Podyum + Genel / Haftalık / Günün Kelimesi / Rütbeler)* | `Mağaza` | `Profil`
* **Sözlük:** Gömülü `assets/data/tdk_4harf.json` (1.983 geçerli 4 harfli TDK kelimesi, resmi TDK anlamları, 219 bol komşulu başlangıç kelimesi)
* **Rütbe Sistemi (Söz & Ustalık):** `Acemi → Harf Avcısı → Sözcük Kurdu → Dilbaz → Kelam Ustası → Söz Üstadı → Efsane Lügat`
* **5'li Joker Havuzu & Oyun Akçesi Ekonomisi (Pay-to-Win yok, maç öncesi max 3 seçim, maçta her jokerden max 1 kullanım):**
  * **Joker Tezgahı (Akçe ile tek tek alma):** `+5 Saniye (30)`, `Harf İpucu (35)`, `PAS (40)`, `Baskı (45)`, `Çift Harf (50)` Akçe *(yeni oyunculara 100 Akçe + 3'er joker hediye)*.
  * **4 Oyun Akçesi Paketi (RevenueCat):** `Avuç Akçe (100)`, `Akçe Kesesi (300)`, `Tüccar Sandığı (750)`, `Hazine Sandığı (2.000)` — Reklamları Kaldır paketi şimdilik yok.
  * **Ödüllü Reklam (AdMob SSV):** İzle → sunucu doğrulamalı rastgele `+1` joker.
* **Modlar & Kurallar:**
  * **Antreman Modu:** Botsuz, süre eklemeli sonsuz zincir + **Günün Kelimesi** + Kişisel Rekor + tek kişilik 3 joker açık (`+5s`, `Çift Harf`, `İpucu`).
  * **Online Hızlı Maç:** `15 → 10 sn` hızlanan tempo, kupa (`+20 / -10`), arka planda 7. sn eşleşme yedeği *(arayüzde bot ifadesi yok)*.
  * **Arkadaşla Oyna:** 4 haneli kod + WhatsApp davet + Rövanş; jokerler açık, kupa etkisiz.
  * **Çıkmaz Sokak:** "Mat" uyarısı çıkmaz, süre normal akar.
  * **Maç Sonu:** Kelime zincirindeki her kelimeye dokununca **"Bu Ne Demek?"** TDK anlamı açılır.
* **Canlı Anahtar Rehberi:** `docs/faz3_kurulum_anahtarlar.md` ve `server/.env.example` hazır (Supabase, AdMob SSV, RevenueCat anahtarları girilince otomatik canlı moda geçer).
* **Tamamlananlar:** Faz 1 ✔, Faz 2 ✔, Faz 3 ✔, Ahşap Görsel Yenileme & Oyun Akçesi ✔, Faz 4 Kodlama/İkon/Splash/Yasal/Deploy Hazırlığı ✔.
* **Yayın İçin Kalan Operasyonel Adımlar (`docs/magaza_metinleri.md` & `docs/faz3_kurulum_anahtarlar.md`):**
  1. `Dockerfile` / `render.yaml` ile online sunucuyu canlıya al ve canlı URL'yi `lib/services/storage_service.dart` içine yaz.
  2. Supabase, AdMob (Android `AndroidManifest.xml` + iOS `Info.plist`) ve RevenueCat canlı anahtarlarını gir.
  3. `docs/gizlilik_politikasi.html` & `docs/kullanim_kosullari.html` sayfalarını HTTPS üzerinden yayınla.
  4. `android/key.properties` oluşturup `flutter build appbundle --release` (Android) / Xcode Archive (iOS TestFlight) al ve mağaza ekran görüntüleriyle yayına gönder.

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

> *"DEVAM_REHBERI.md dosyasını oku. Google Play 11/11 kurulum, 4 Akçe ürünü, AdMob + SSV, RevenueCat (4 ürün + Offering + Webhook + API Key), GitHub Secrets, Render canlı güvenlik ayarları ve 1.0.0+2 sürüm hazırlığı tamamlandı. Şimdi GitHub Actions'tan son canlı 1.0.0+2 .aab paketini alıp Google Play Kapalı Test (12 testçi / 14 gün) ve iOS TestFlight adımlarıyla devam edelim."*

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
* **Tamamlananlar:** Faz 1 ✔, Faz 2 ✔, Faz 3 ✔, Ahşap Görsel Yenileme & Oyun Akçesi ✔, Faz 4 (Ses/Haptic, Rütbe Atlama, İkon/Splash, Yasal Metinler, Hesap Silme, 5 Mağaza Görseli + `1024×500` Özellik Grafiği) ✔.
* **Canlıya Alınan Sistemler (13 Aralık 2026):**
  * **GitHub Deposu & CI/CD:** `https://github.com/mesutdrmz-source/dort-harf` (`main` — `.github/workflows/ci_release.yml` sunucu/Flutter testleri + imzalı Android `.apk` & `.aab` otomatik üretir).
  * **Canlı Oyun Sunucusu (Render + Supabase):** `https://dort-harf-server.onrender.com/health` (`storageMode: "supabase"`, 1.983 TDK kelimesi, Flutter varsayılan `SERVER_URL` buna ayarlı).
  * **Canlı Yasal Sayfalar (GitHub Pages):** `https://mesutdrmz-source.github.io/dort-harf/gizlilik_politikasi.html`, `kullanim_kosullari.html` ve `hesap_silme.html`.
  * **Android Yayın Paketi:** `com.dortharf.dort_harf` — gerçek Upload Keystore (`android/app/upload-keystore.jks` + GitHub Secrets) ile imzalı `app-release.aab` (Run `#49123157729`) **Google Play Dahili Test**'e yüklendi ve kabul edildi!
  * **Hazır Mağaza Görselleri:** `web/icons/Icon-512.png`, `docs/store_screenshots/feature_graphic_1024x500.png`, `docs/store_screenshots/promo/` (5 adet `1080×1920`), `docs/store_screenshots/product_icons/` (4 adet `512×512` Akçe paketi PNG simgesi).
* **Bugün Tamamlananlar (14 Aralık 2026):**
  * **Google Play Kontrol Paneli:** **11/11 tamamlandı** ✔ (Oturum açma bilgileri: Hayır, Hedef kitle: 13+, Veri güvenliği + Hesap silme URL'si, Reklam Kimliği `AD_ID`: Evet, Resmi kurum / Finans / Sağlık, Kategori: Oyun → Kelime & İletişim).
  * **Özel Hesap Silme Sayfası:** `docs/hesap_silme.html` oluşturuldu, `docs/index.html` güncellendi ve GitHub Pages'te yayınlandı (`https://mesutdrmz-source.github.io/dort-harf/hesap_silme.html`).
  * **Google Play 4 Oyun Akçesi Ürünü (Tek Seferlik Ürünler):** `dort_harf_akce_100` (19,99 TL), `dort_harf_akce_300` (49,99 TL), `dort_harf_akce_750` (99,99 TL), `dort_harf_akce_2000` (219,99 TL) — 512×512 PNG simgeleri ve `standart` satın alma seçeneğiyle **4/4 Etkin** ✔.
  * **Google AdMob:** Android uygulaması + `Odullu_Joker` Ödüllü Reklam birimi oluşturuldu; SSV URL (`https://dort-harf-server.onrender.com/api/admob/ssv`, test `user_id: admob_ssv_test`) doğrulandı ✔ *(App ID ve Rewarded ID kullanıcıda notlu)*.
  * **RevenueCat + Google Cloud + Play Console Bağlantısı:** `Dört Harf` projesi + `Dört Harf Android` (`com.dortharf.dort_harf`) eklendi; Google Cloud (`kahvefali-38612`) üzerinde `Google Play Android Developer API` + `Cloud Pub/Sub API` açıldı; `n-revenuecat@kahvefali-38612.iam.gserviceaccount.com` hesabına `Pub/Sub Admin` + `Monitoring Viewer` ve Play Console yetkileri verilip JSON anahtarı yüklendi (`App updated successfully`) ✔.
* **15 Aralık 2026 Tamamlananlar:**
  * **RevenueCat:** 4 Consumable ürün eklendi, `default` (Current) offering içine 4 paket (`akce_100/300/750/2000`) bağlandı, Webhook (`https://dort-harf-server.onrender.com/api/webhooks/revenuecat`) + Android SDK API Key (`goog_...`) alındı ✔.
  * **GitHub Secrets & Render:** `ADMOB_ANDROID_APP_ID`, `ADMOB_ANDROID_REWARDED_ID`, `REVENUECAT_ANDROID_KEY` GitHub Secrets'a; `REVENUECAT_WEBHOOK_SECRET`, `ALLOW_DEV_REWARDS=false`, `ADMOB_VERIFY_SIGNATURE=true` Render'a girildi ✔.
  * **Canlı Release Güvenliği & Sürüm `1.0.0+2`:** `pubspec.yaml` → `1.0.0+2`; `lib/services/monetization_service.dart` ve `server/src/monetization.ts` içine `:standart` ürün ID ayrıştırma güvencesi + canlı mobil derlemede çevrimdışı bedava Akçe/joker düşüşü engeli eklendi ✔.
* **Kalan Son Adım:**
  1. Güncellenen 3 dosyayı (`pubspec.yaml`, `lib/services/monetization_service.dart`, `server/src/monetization.ts`) GitHub'a yükleyip Actions'tan imzalı `1.0.0+2` `app-release.aab` paketini indir.
  2. Google Play Console → **Kapalı Test** (12 test kullanıcısı / 14 gün) başlat; ardından iOS TestFlight hazırlığını yap.

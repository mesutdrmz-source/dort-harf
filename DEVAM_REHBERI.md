# Dört Harf: Kelime Zinciri — Devam Rehberi

Bu proje **Faz 1**, **Faz 2**, **Faz 3**, **Sıcak & Klasik Ahşap Görsel Yenileme**, **Faz 4 (Ses/Rütbe Cilası, İkon/Splash, Yasal Metinler, Hesap Silme, Mağaza & Deploy Hazırlığı)** ve **v1.0.1 Güncellemesi (19 Aralık 2026)** tamamlanmış durumdadır. Tüm sunucu (`7/7`) ve Flutter (`16/16`) testleri ile `flutter analyze` (`0` hata) geçmiş, **`1.0.1`** sürümü hem **iOS App Store** hem de **Android Google Play Kapalı Test** incelemesine gönderilmiştir.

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

> *"DEVAM_REHBERI.md dosyasını oku. v1.0.1 sürümü hem iOS App Store incelemesine (Marketing URL dahil) hem de Android Google Play Kapalı Test incelemesine (1.0.1+3 + Web sitesi URL'si dahil) gönderildi; kök app-ads.txt canlı. Şimdi Apple onayı sonrası AdMob iOS Verify app kontrolü ve/veya ~29 Aralık sonrası Google Play Üretime Geçiş + Android AdMob bağlama adımlarıyla devam edelim."*

---

## 4. Kesinleşen Proje Özeti (Hızlı Hafıza)
* **Mağaza Adı:** `Dört Harf: Kelime Zinciri` (İkon adı: `Dört Harf`)
* **Güncel Sürüm:** `1.0.1+3` (`pubspec.yaml`)
* **Hedef Platform:** iOS (`com.dortharf.dortHarf`) + Android (`com.dortharf.dort_harf`) — Flutter + Node.js/Socket.io + Supabase
* **Görsel Kimlik:** **Sıcak & Klasik Ahşap** — tüm doku ve illüstrasyonlar `assets/images/` içinde gerçek optimize JPEG olarak gömülü (ceviz masa, parşömen kağıt, meşe taşlar, **12 avatar madalyonu** — `avatar_owl`, `avatar_crown`, `avatar_hourglass`, `avatar_lantern`, `avatar_key`, `avatar_scroll` dahil, `Oyna` ekranı yatay vitrin görseli `home_showcase_banner.jpg`, zümrüt-pirinç **Online Hızlı Maç** kartı, ödüllü reklam kartı, 4 mod görseli, 4 Akçe paketi + sikke, zafer/süre doldu armaları; vektör çizim yok).
* **4 Alt Sekme:** `Oyna` *(vitrin görseli + tam başlıklı Online Hızlı Maç + Arkadaşla Oyna + Antreman + Ödüllü Reklam kartı + `?` Nasıl Oynanır butonu)* | `Sıralama` *(Top-3 Podyum + Genel / Haftalık / Günün Kelimesi / 15 Rütbe)* | `Mağaza` | `Profil`
* **İnteraktif Rehber:** İlk kez giren ve `1.0.0 → 1.0.1` güncelleyen oyunculara tek sefer otomatik açılan, `?` / `Profil → Nasıl Oynanır?` üzerinden tekrar erişilebilen **3 adımlı "Nasıl Oynanır?"** penceresi (`lib/widgets/how_to_play_dialog.dart`).
* **Sözlük:** Gömülü `assets/data/tdk_4harf.json` (1.983 geçerli 4 harfli TDK kelimesi, resmi TDK anlamları, 219 bol komşulu başlangıç kelimesi)
* **Rütbe Sistemi (15 Rütbe — Flutter `lib/models/rank_tier.dart` & Sunucu `server/src/bot.ts` senkron):** `Acemi (0) → Hece Çırağı (60) → Harf Avcısı (140) → Kelime Kaşifi (240) → Sözcük Kurdu (360) → Zincir Örücü (500) → Dilbaz (680) → Kalem Erbabı (880) → Kelam Ustası (1100) → Söz Mimarı (1350) → Lügat Bekçisi (1650) → Söz Üstadı (2000) → Bilge Hatip (2400) → Söz Sultanı (2900) → Efsane Lügat (3500)`
* **Profil & İlk Kurulum:** Kullanıcı adı ve **12 avatar** seçimi ilk girişte kalıcı olarak yapılır (sonradan düzenleme kapalı). Profil ekranında ceviz-pirinç rütbe/kupa/sonraki rütbe ilerleme plaketi, 4 istatistik kutusu, Ses/Titreşim ayarları, `Nasıl Oynanır?` butonu ve Yasal/Hesap Silme bağlantıları yer alır.
* **5'li Joker Havuzu & Oyun Akçesi Ekonomisi (Pay-to-Win yok, maç öncesi max 3 seçim, maçta her jokerden max 1 kullanım):**
  * **Joker Tezgahı (Akçe ile tek tek alma):** `+5 Saniye (30)`, `Harf İpucu (35)`, `PAS (40)`, `Baskı (45)`, `Çift Harf (50)` Akçe *(yeni oyunculara 100 Akçe + 3'er joker hediye)*.
  * **4 Oyun Akçesi Paketi (RevenueCat):** `dort_harf_akce_100` (19,99 TL), `dort_harf_akce_300` (49,99 TL), `dort_harf_akce_750` (99,99 TL), `dort_harf_akce_2000` (219,99 TL) — Reklamları Kaldır paketi şimdilik yok.
  * **Ödüllü Reklam (AdMob SSV):** İzle → sunucu doğrulamalı rastgele `+1` joker.
  * **Geçiş Reklamı (AdMob Interstitial):** İlk tamamlanan oyundan sonra gösterilir, sonraki 5 oyunda atlanır (`1, 7, 13, ...`).
  * **`app-ads.txt`:** `https://mesutdrmz-source.github.io/app-ads.txt` *(kök `mesutdrmz-source.github.io` reposu, `200 OK`, `google.com, pub-2404119063400566, DIRECT, f08c47fec0942fa0`)*.
* **Modlar & Kurallar:**
  * **Antreman Modu:** Botsuz, süre eklemeli sonsuz zincir + **Günün Kelimesi** + Kişisel Rekor + tek kişilik 3 joker açık (`+5s`, `Çift Harf`, `İpucu`).
  * **Online Hızlı Maç:** `15 → 10 sn` hızlanan tempo, kupa (`+20 / -10`), arka planda 7. sn eşleşme yedeği *(arayüzde bot ifadesi yok)*.
  * **Arkadaşla Oyna:** 4 haneli kod + WhatsApp davet + Rövanş; jokerler açık, kupa etkisiz.
  * **Çıkmaz Sokak:** "Mat" uyarısı çıkmaz, süre normal akar.
  * **Maç Sonu:** Kelime zincirindeki her kelimeye dokununca **"Bu Ne Demek?"** TDK anlamı açılır.
* **Canlı Anahtar Rehberi:** `docs/faz3_kurulum_anahtarlar.md` ve `server/.env.example` hazır (Supabase, AdMob SSV, RevenueCat anahtarları girilince otomatik canlı moda geçer).
* **Tamamlananlar:** Faz 1 ✔, Faz 2 ✔, Faz 3 ✔, Ahşap Görsel Yenileme & Oyun Akçesi ✔, Faz 4 ✔, v1.0.1 iOS & Android Gönderimleri ✔.
* **Canlıya Alınan Sistemler (13 Aralık 2026):**
  * **GitHub Deposu & CI/CD:** `https://github.com/mesutdrmz-source/dort-harf` (`main` — `.github/workflows/ci_release.yml` sunucu/Flutter testleri + imzalı Android `.apk` & `.aab` otomatik üretir).
  * **Canlı Oyun Sunucusu (Render + Supabase):** `https://dort-harf-server.onrender.com/health` (`storageMode: "supabase"`, `1983` TDK kelimesi, `219` başlangıç).
  * **Canlı Yasal Sayfalar (GitHub Pages):** `https://mesutdrmz-source.github.io/dort-harf/gizlilik_politikasi.html`, `kullanim_kosullari.html` ve `hesap_silme.html`.
  * **Android İmzalama:** Gerçek Upload Keystore (`android/app/upload-keystore.jks` + GitHub Secrets) ile imzalı paketler Google Play'e kabul ediliyor.
  * **Hazır Mağaza Görselleri:** `web/icons/Icon-512.png`, `docs/store_screenshots/feature_graphic_1024x500.png`, `docs/store_screenshots/promo/` (5 adet `1080×1920`), `docs/store_screenshots/product_icons/` (4 adet `512×512` Akçe paketi PNG simgesi).
* **14–15 Aralık 2026 Tamamlananlar (Özet):**
  * **Google Play Kontrol Paneli & Ürünler:** 11/11 tamamlandı; 4 Oyun Akçesi ürünü (`dort_harf_akce_100/300/750/2000`, `standart` seçeneğiyle) 4/4 Etkin ✔.
  * **AdMob & RevenueCat:** Android `Odullu_Joker` birimi + SSV URL doğrulandı; RevenueCat `default` offering, Webhook ve `goog_...` API Key bağlandı; GitHub Secrets & Render canlı güvenlik ayarları (`ALLOW_DEV_REWARDS=false`, `ADMOB_VERIFY_SIGNATURE=true`) girildi ✔.
  * **Canlı Release Güvenliği:** `lib/services/monetization_service.dart` ve `server/src/monetization.ts` içine `:standart` ürün ID ayrıştırma ve canlı mobil derlemede çevrimdışı bedava düşüş engeli eklendi; Kapalı Test (~15 Aralık) başlatıldı ✔.
* **19 Aralık 2026 Tamamlananlar (v1.0.1):**
  * **`app-ads.txt` Yayını:** Kök `mesutdrmz-source.github.io` reposunda `https://mesutdrmz-source.github.io/app-ads.txt` yayınlandı ve `200 OK` / içerik eşleşmesi doğrulandı ✔.
  * **AdMob iOS Bağlantısı & Geçiş Reklamı Birimleri:** iOS uygulaması (`ca-app-pub-2404119063400566~9355402680`, App Store ID `6847594619`) AdMob'da bağlandı; iOS ve Android geçiş reklamı birimleri açılıp Codemagic (`ADMOB_IOS_INTERSTITIAL_ID`) ve GitHub Secrets'a (`ADMOB_ANDROID_INTERSTITIAL_ID`) eklendi ✔.
  * **v1.0.1 (`1.0.1+3`) Geliştirme & Doğrulama:** Yeni Oyna vitrini ve tam başlıklı Online Hızlı Maç kartı, Oyna'da ödüllü reklam kartı, Geçiş Reklamı (1. oyun + 5 oyun ara), 15 rütbe, 12 avatarlı ilk giriş, sadeleştirilmiş tasarımsal Profil ekranı ve interaktif 3 adımlı "Nasıl Oynanır?" rehberi kodlanıp doğrulandı (`7/7` sunucu, `16/16` Flutter, `0` analyze hatası) ✔.
  * **iOS (`com.dortharf.dortHarf`):** `1.0` App Store'da canlı; **`1.0.1`** Codemagic üzerinden derlenip `Marketing URL = https://mesutdrmz-source.github.io/dort-harf/` eklenerek Apple incelemesine gönderildi (`1 Item Submitted`) ✔.
  * **Android (`com.dortharf.dort_harf`):** GitHub Actions (`Run #50521500389`) imzalı **`1.0.1 (3)`** `.aab` paketi Google Play Kapalı Test (Alpha) kanalına yeni sürüm olarak yüklendi ve **Mağaza ayarları → Web sitesi** alanına `https://mesutdrmz-source.github.io/dort-harf/` kaydedildi (14 günlük Kapalı Test sayacı ~15 Aralık'tan beri kesintisiz devam ediyor) ✔.
  * **Canlı Sunucu:** `https://dort-harf-server.onrender.com/health` (`storageMode: "supabase"`, `1983` kelime, `219` başlangıç) aktif ve 15 rütbe / 12 avatar ile güncel ✔.
* **Kalan Son Adımlar:**
  1. Apple `1.0.1` onaylanıp yayına girince birkaç saat sonra AdMob → *Uygulamalar → Dört Harf (iOS) → Uygulama ayarları → Verify app* (veya *app-ads.txt → Güncellemeleri kontrol edin*) ile doğrulamayı tamamla (`Onay durumu: Hazır` olunca reklamlar yeni derleme gerekmeden otomatik açılır).
  2. ~**29 Aralık 2026** (14 günlük Kapalı Test dolunca): Google Play Console'dan **Üretime Geçiş (Production)** başvurusunu yap; Android yayına geçince AdMob'da Android uygulamasını Play Store'a bağlayıp `Verify app` yap.
  3. Aktif oyuncu sayısı artınca Render sunucusunu uyku moduna geçmeyen `Starter` plana yükseltmeyi değerlendir.

# Faz 3 — Canlı Anahtar Bağlama Rehberi (Supabase, AdMob & RevenueCat)

Faz 3 altyapısı **çift modlu** çalışır:
* **Şu an (anahtarsız):** Yerel sunucu depolaması, canlı test liderlik tabloları, Web/geliştirme ödüllü reklam SSV simülasyonu ve 5'li / 15'li joker paketi simülasyonu ile her şey uçtan uca çalışır.
* **Canlıya geçerken:** Aşağıdaki anahtarları girdiğin anda hiçbir kod değişikliği yapmadan gerçek Supabase, Google AdMob SSV ve RevenueCat moduna geçer.

---

## 1. Supabase (Bulut Profil, Auth & Liderlik Tabloları)

1. [Supabase](https://supabase.com) panelinde yeni proje oluştur.
2. **SQL Editor**'de `server/supabase_schema.sql` dosyasının tamamını çalıştır.
3. **Authentication → Providers** altından:
   * **Anonymous Sign-Ins** seçeneğini aç *(sıfır-engelli misafir girişi)*.
   * İlerleme kaydetme için **Google** ve **Apple** sağlayıcılarını aktif et.
4. **Sunucu (`server/.env`):**
   ```env
   SUPABASE_URL=https://xxxx.supabase.co
   SUPABASE_SERVICE_ROLE_KEY=eyJ...
   ```
5. **Flutter (`--dart-define`):**
   ```powershell
   flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=eyJ...
   ```

---

## 2. Google AdMob (Ödüllü Reklam + SSV)

1. AdMob panelinde Android ve iOS uygulamaları için birer **Rewarded (Ödüllü)** reklam birimi oluştur.
2. Reklam birimi ayarlarında **Server-Side Verification (SSV)** bölümüne sunucunun canlı adresini gir:
   ```text
   https://<senin-sunucun>/api/admob/ssv
   ```
3. **Sunucu (`server/.env`):**
   ```env
   ADMOB_VERIFY_SIGNATURE=true
   ALLOW_DEV_REWARDS=false
   ```
4. **Flutter (`--dart-define`):** *(Girilmezse Google'ın resmi test reklam ID'leri kullanılır)*
   ```powershell
   --dart-define=ADMOB_ANDROID_REWARDED_ID=ca-app-pub-.../...
   --dart-define=ADMOB_IOS_REWARDED_ID=ca-app-pub-.../...
   ```
5. Android `AndroidManifest.xml` ve iOS `Info.plist` içine AdMob App ID (`GADApplicationIdentifier`) ekle *(Faz 4 mağaza paketleme adımında eklenecek)*.

---

## 3. RevenueCat (4 Oyun Akçesi Paketi)

1. Google Play Console & App Store Connect'te **Consumable (Tüketilebilir)** dört ürün oluştur:
   * `dort_harf_akce_100` — **Avuç Akçe** (`100 Akçe`)
   * `dort_harf_akce_300` — **Akçe Kesesi** (`300 Akçe`)
   * `dort_harf_akce_750` — **Tüccar Sandığı** (`750 Akçe`)
   * `dort_harf_akce_2000` — **Hazine Sandığı** (`2.000 Akçe`)
2. RevenueCat panelinde bu 4 ürünü **Current Offering** altına ekle. Oyuncular aldıkları Akçeler ile Mağaza → Joker Tezgahı'ndan istedikleri jokeri tek tek satın alabilir.
3. RevenueCat **Integrations → Webhooks** bölümüne sunucu adresini ve Bearer gizli anahtarını gir:
   * **URL:** `https://<senin-sunucun>/api/webhooks/revenuecat`
   * **Authorization Header:** `Bearer <REVENUECAT_WEBHOOK_SECRET>`
4. **Sunucu (`server/.env`):**
   ```env
   REVENUECAT_WEBHOOK_SECRET=<rastgele-guclu-anahtar>
   ```
5. **Flutter (`--dart-define`):**
   ```powershell
   --dart-define=REVENUECAT_ANDROID_KEY=goog_...
   --dart-define=REVENUECAT_IOS_KEY=appl_...
   ```

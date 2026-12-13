# Dört Harf: Kelime Zinciri — Teknik Mimari & Yol Haritası

Tüm oyun tasarımı ve mağaza hesapları (Google Play, Apple Developer, AdMob + RevenueCat) hazır olduğuna göre, iOS ve Android için belirlediğimiz uçtan uca teknik mimari ve geliştirme fazları aşağıdadır.

---

## 1. Sistem Mimarisi

```mermaid
flowchart LR
    subgraph Mobile["Mobil Uygulama (Flutter - iOS & Android)"]
        UI["Sıcak Ahşap UI + Türkçe Klavye"]
        LocalDict["Gömülü 4 Harfli TDK Sözlük & Anlamlar (~300 KB)"]
        AdsIAP["Google AdMob + RevenueCat"]
    end

    subgraph Backend["Sunucu Katmanı"]
        GameServer["Node.js + TypeScript + Socket.io (Maç Motoru, 15->10s Sayaç, 7.sn Bot)"]
        DB["Supabase (PostgreSQL + Misafir/Google/Apple Auth)"]
    end

    UI <-->|"WebSocket (Online 1v1 & Arkadaş Odası)"| GameServer
    UI <-->|"REST / SDK (Profil, Sıralama, Günün Kelimesi)"| DB
    GameServer <-->|"Maç Sonucu, Kupa, Joker Doğrulama"| DB
    AdsIAP -->|"Ödüllü Reklam SSV / Satın Alma Webhook"| DB
```

---

## 2. Teknoloji Yığını Özeti

| Katman | Seçilen Teknoloji | Görevi |
| :--- | :--- | :--- |
| **Mobil Uygulama** | **Flutter (Dart)** | Tek kod tabanıyla iOS & Android; akıcı 60/120 FPS ahşap taş animasyonları, özel Türkçe klavye, ses & titreşim. |
| **Gerçek Zamanlı Sunucu** | **Node.js + TypeScript + Socket.io** | Sunucu otoriteli 1v1 maç yönetimi, 15 → 10 sn tur sayacı, 7. sn akıllı bot, arkadaş odaları & rövanş, kopma tespiti. |
| **Veritabanı & Kimlik** | **Supabase (PostgreSQL + Auth)** | Misafir girişi, Google/Apple bağlama, profil, *Söz & Ustalık* rütbeleri, liderlik tabloları, Günün Kelimesi, joker envanteri. |
| **Sözlük & Graf** | **Önceden Hazırlanmış JSON/SQLite** | TDK Güncel Türkçe Sözlük 4 harfli madde başları + kısa anlamlar + komşuluk grafiği (hem telefonda hem sunucu RAM'inde). |
| **Gelir Modeli** | **Google AdMob + RevenueCat** | Ödüllü reklam ile sunucu doğrulamalı rastgele joker kazanımı; ileride joker paketleri, Reklamları Kaldır ve temalar. |

---

## 3. Aşamalı Geliştirme Yol Haritası (4 Faz)

### Faz 1 — Çekirdek Oyun & Antreman Modu (İlk Oynanabilir Sürüm)
* TDK 4 harfli kelime + anlam veri setinin temizlenmesi ve bol komşulu başlangıç kelimelerinin çıkarılması.
* **Sıcak & Klasik Ahşap** tasarım sistemi, 4 ahşap harf taşı ve tek dokunuşla hızlı Türkçe klavye.
* **Antreman Modu:** Süre eklemeli sonsuz zincir, kişisel rekor, tek kişilik uyumlu 3 joker (`+5s`, `Çift Harf`, `İpucu`), yanlış kelimede kırmızı titreme + uyarı sesi.
* Maç sonu etkileşimli kelime zinciri ve **"Bu Ne Demek?"** TDK anlam kartı.

### Faz 2 — Online Altyapı & Çok Oyunculu Modlar
* Supabase veritabanı şeması ve sıfır-engelli misafir girişi (+ Google/Apple bağlama).
* Node.js + Socket.io sunucusu: sunucu taraflı kelime/süre doğrulama.
* **Online Hızlı Mod:** Maç öncesi 5 jokerden 3'lü deste seçimi, 15 → 10 sn hızlanan tempo, 7. saniyede devreye giren akıllı bot.
* **Arkadaşla Oyna:** Davet kodu, tek tuşla WhatsApp'tan paylaşım, kupa etkisiz + joker açık maç ve maç sonu **Rövanş**.

### Faz 3 — İlerleme, Günlük Mod & Gelir Modeli
* **Söz & Ustalık** 7 kademeli rütbe/kupa sistemi ve profil istatistik ekranı.
* **Günün Kelimesi** modu + Haftalık / Genel / Günlük liderlik tabloları.
* **Google AdMob** ödüllü reklam entegrasyonu (sunucu taraflı doğrulamalı rastgele joker ödülü) ve **RevenueCat** paket altyapısı.

### Faz 4 — Cila, Test & Mağaza Yayını
* Ahşap taş tıkırtısı, son 3 saniye kronometre tik-takı, dokunsal titreşim (haptic) ve rütbe atlama efektleri.
* Uygulama ikonu, Google Play & App Store ekran görüntüleri ve gizlilik/yasal metinler.
* Android & iOS test dağıtımları (Internal Testing / TestFlight) ve mağaza yayını.

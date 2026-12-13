# Dört Harf: Kelime Zinciri — Oyun Tasarım Belgesi

Bu doküman, şu ana kadar kesinleştirdiğimiz tüm tasarım kararlarını tek yerde toplar.

---

## 1. Oyun Kimliği
* **Mağaza Adı:** **Dört Harf: Kelime Zinciri** *(Uygulama ikonu kısa adı: **Dört Harf**)*
* **Hedef Platform:** iOS ve Android (çapraz platform)
* **Görsel Tarz:** **Sıcak & Klasik (Ahşap & Kağıt)** — dokunsal ahşap harf taşları, parşömen/krem kağıt dokusu, sıcak kahve/ceviz tonları ve pirinç detaylar.

![Sıcak ve Klasik Ahşap Konsept](./style_2_classic_wood.jpg)

---

## 2. Temel Oynanış ve Kurallar
* **Kelime Havuzu:** TDK sözlüğündeki 4 harfli anlamlı Türkçe kelimeler.
* **Başlangıç Kelimesi:** Oyun tıkanmasın diye bol komşulu kelimelerden seçilir.
* **Hızlı Kontrol (UX):** Ekrandaki 4 büyük ahşap harf kutusundan değiştirilecek harfe dokunulur ve alttaki Türkçe klavyeden tek harfe basılarak anında hamle yapılır.
* **Tekrar Yasağı:** Aynı maç içinde kullanılan bir kelime tekrar yazılamaz.
* **Çıkmaz Sokak Kuralı:** Rakibi hamlesiz bırakmak stratejik bir galibiyet yoludur. Oyun çıkmaz sokakta anında "Mat" uyarısı vermez (ezberciliği önlemek için); süre normal akar ve rakibin jokeri varsa kullanabilir.
* **Yanlış Kelime Geri Bildirimi:** Kutu kırmızı yanıp titrer, kısa bir uyarı sesi gelir ve süre akmaya devam eder.
* **Online Tur Süresi:** 15 saniyeden başlar, turlar ilerledikçe 10 saniyeye kadar hızlanır.
* **Maç Sonu "Bu Ne Demek?":** Maç bittikten sonra oluşturulan zincirdeki herhangi bir kelimeye dokunularak TDK anlamı görülebilir.

---

## 3. Oyun Modları
1. **Antreman Modu (Tek Kişilik):**
   * Bot yok; oyuncu kendi kendine oynar.
   * Süre akar, her geçerli kelimede süre uzar (en uzun zincir hedefi).
   * **Kişisel Rekor** kaydı tutulur.
   * **Günün Kelimesi:** O gün herkesin aynı başlangıç kelimesiyle yarıştığı günlük mod.
2. **Online Hızlı Mod:**
   * Rastgele rakiple 1v1 eşleşme.
   * **7. saniyeden sonra** gerçek oyuncu bulunamazsa gerçekçi oynayan akıllı bot devreye girer.
   * Kupa/puan kazanımı, rütbe yükselme ve profil istatistikleri.
3. **Arkadaşla Oyna:**
   * Kısa davet kodu üretimi + tek tuşla **WhatsApp'tan Davet Et** paylaşımı.
   * Maç sonunda aynı odada tek tuşla **Rövanş (Tekrar Oyna)**.

---

## 4. Rütbe / Lig Sistemi (Söz & Ustalık)
1. **Acemi**
2. **Harf Avcısı**
3. **Sözcük Kurdu**
4. **Dilbaz**
5. **Kelam Ustası**
6. **Söz Üstadı**
7. **Efsane Lügat**

---

## 5. Joker Sistemi & Gelir Modeli (Pay-to-Win Yok)
* **Maç Öncesi Seçim (Deste):** Oyuncu maça girmeden önce havuzdan **en fazla 3 joker** seçer; maç sırasında değiştiremez.
* **Kullanım Sınırı:** Bir maçta her jokerden **en fazla 1 kez** kullanılabilir.
* **Ödüllü Reklam:** Oyuncu ödüllü reklam izleyerek rastgele 1 joker kazanabilir.
* **İleriye Dönük Ek Gelir Kapıları:** Reklamları Kaldır paketi, kozmetik tahta/taş temaları, profil çerçeveleri.

### Başlangıç 5'li Joker Havuzu
1. **PAS:** Kelime aynı kalır, sıra rakibe geçer *(üst üste kullanılamaz)*.
2. **+5 Saniye:** O turdaki süreyi 5 saniye uzatır.
3. **Çift Harf:** O turda 1 yerine 2 harf birden değiştirebilme.
4. **İpucu:** Değiştirilebilecek geçerli bir harf kutusunu parlatır.
5. **Baskı / Hızlandır:** Rakibin sıradaki tur süresini kısaltır.

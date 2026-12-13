# Dört Harf: Kelime Zinciri — Ekran Akışları (UX Haritası)

Oyunun ilk açılıştan maç sonuna kadar tüm ekranları, geçişleri ve kritik kullanıcı deneyimi detayları aşağıdadır.

---

## Genel Ekran Haritası

```mermaid
flowchart TD
    Splash["Açılış / Hızlı Giriş (Misafir + Kullanıcı Adı)"] --> Home["Ana Menü (Oyna)"]

    Home --> NavRank["Sıralama Sekmesi"]
    Home --> NavProfile["Profil & Joker Çantası"]

    Home --> QuickPrep["Maç Öncesi: 3 Joker Seçimi"]
    Home --> FriendMenu["Arkadaşla Oyna (Oda Kur / Katıl)"]
    Home --> TrainMenu["Antreman Modu (Sonsuz Zincir / Günün Kelimesi)"]

    QuickPrep --> Matchmaking["Rakip Aranıyor (7 sn sonra Akıllı Bot)"]
    FriendMenu --> FriendPrep["Oda Bekleme + WhatsApp Davet + 3 Joker Seçimi"]

    Matchmaking --> GameOnline["Online Oyun Ekranı (15s -> 10s)"]
    FriendPrep --> GameOnline
    TrainMenu --> GameSolo["Antreman Oyun Ekranı (Süre Eklemeli)"]

    GameOnline --> PostOnline["Maç Sonu: Sonuç + Kupa + Kelime Zinciri"]
    GameSolo --> PostSolo["Antreman Sonu: Rekor + Kelime Zinciri"]

    PostOnline --> MeaningModal["Bu Ne Demek? (TDK Anlam Kartı)"]
    PostSolo --> MeaningModal

    PostOnline -->|"Yeni Maç / Rövanş"| Matchmaking
    PostOnline -->|"Ana Menü"| Home
    PostSolo -->|"Tekrar Dene"| GameSolo
```

---

## 1. İlk Açılış & Giriş (Sıfır Engel)
* Kullanıcıyı uzun kayıt formlarıyla yormamak için **anında misafir girişi** yapılır.
* İlk açılışta sadece tek bir soru: **"Sana nasıl hitap edelim?"** (Kullanıcı adını yazar, isterse hazır avatarlardan birini seçer ve direkt Ana Menüye geçer).
* Google / Apple ile hesap bağlama zorunlu değildir; Profil ekranında "İlerlemeni kaydet" seçeneği olarak sunulur.
* İlk oynanan elde sadece 1 kez görünen minik parmak/ipucu balonu: *"Değiştirmek istediğin harfe dokun, tek tuşla yeni kelime yaz!"*

---

## 2. Ana Menü (Oyna Ekranı)
Sıcak parşömen kağıt zemin ve ahşap/pirinç butonlarla sade, ferah bir ana ekran:
* **Üst Bar:**
  * Sol üst: Avatar + Kullanıcı adı + Rütbe rozeti *(örn. Sözcük Kurdu)* ve kupa sayısı.
  * Sağ üst: Toplam joker göstergesi (dokununca Joker Çantası açılır) + Ayarlar ikonu (ses, titreşim).
* **Orta Alan (3 Ana Mod Kartı):**
  1. **Online Hızlı Maç** *(En büyük, öne çıkan ana buton)*
  2. **Arkadaşla Oyna** *(Oda Kur / Koda Katıl)*
  3. **Antreman Modu** *(Altında "Günün Kelimesi" küçük rozeti ve mevcut rekorun görünür)*
* **Alt Sekme Çubuğu (3 Temiz Sekme):**
  * **Oyna** | **Sıralama** | **Profil & Jokerler**

---

## 3. Maç Öncesi Joker Seçimi (Deste Ekranı)
* **Akıllı Hafıza (Hız İçin Kritik):** Oyuncu her maç öncesi sıfırdan 3 joker seçmekle uğraşmaz. En son kullandığı 3 joker slotlarda **hazır seçili** gelir; isterse 1 saniyede değiştirir, istemezse tek dokunuşla **"Maça Başla"** der.
* 5 jokerlik ahşap raftan üstteki 3 slota seçilir: `PAS`, `+5 Saniye`, `Çift Harf`, `İpucu`, `Baskı`.
* Envanterde `0` adet kalan joker soluk görünür; dokununca direkt **"Reklam İzle → Rastgele Joker Kazan"** seçeneği açılır.

### Eşleşme & Arkadaş Odası
* **Online Hızlı Mod:** "Rakip Aranıyor..." animasyonu başlar. İlk **7 saniye** gerçek oyuncu aranır; bulunamazsa 7. saniyede akıllı bot devreye girer, iki oyuncunun kartı (Avatar + Rütbe) 1.5 saniye görünür ve maç başlar.
* **Arkadaşla Oyna:**
  * **Oda Kur:** 4-6 haneli kod üretilir (örn. `4829`), altında **"Kodu Kopyala"** ve **"WhatsApp'tan Davet Et"** butonları yer alır. Ev sahibi beklerken 3 jokerini seçer.
  * **Koda Katıl:** Kod girilir, 3 joker seçilir ve her iki taraf hazır olunca maç başlar.

---

## 4. Oyun Ekranı (Ana Sahne)

### Online Maç Görünümü
* **Üst Bar:** Sol ve sağda oyuncuların ahşap çerçeveli kartları (sıra kimdeyse çerçevesi altın rengi parlar), ortada pirinç kronometre (`15` → turlar ilerledikçe `10` sn) ve `Tur X` etiketi.
* **Kelime Zinciri Alanı:** Önceki kelimeler parşömen şeritler halinde yukarı doğru akar (son 2-3 kelime görünür; istenirse yukarı kaydırılarak o maçta hangi kelimelerin kullanıldığına hızlıca bakılabilir).
* **4 Büyük Ahşap Harf Taşı:**
  * Sıra sendeyse değiştirmek istediğin harfe dokunursun; taş hafifçe yükselir ve altın parıltı alır.
  * Alttaki Türkçe klavyeden (Ç, Ğ, İ, Ö, Ş, Ü dahil) **tek harfe** basıldığında kelime **anında** kontrol edilir.
  * **Doğruysa:** Tok bir ahşap taş sesi gelir, kelime zincire yukarı kayar, sıra rakibe geçer.
  * **Yanlışsa:** Taşlar kırmızı yanıp titrer, kısa uyarı sesi gelir ve süre akmaya devam eder.
  * **Çift Harf Jokeri Aktifse:** Oyuncu sırayla 2 farklı kutuyu değiştirir; 2. harfe basıldığı anda kelime **otomatik** kontrol edilir *(test sürecinde gerekirse onay tuşuna çevrilebilir)*.
* **Joker Barı:** 4 taşın hemen altında seçilen 3 pirinç joker madalyonu. Kullanılan joker kararır; rakip bir önceki turda `PAS` kullandıysa senin `PAS` butonun o tur pasif (kilitli) görünür.
* **Sıra Rakipteyken:** Klavye pasif/soluk olur ama mevcut kelime ve zincir görünür kalır (oyuncu kendi sırası gelmeden kafasında sonraki hamleleri düşünebilir).

### Antreman Modu Görünümü
* Üstte 2 oyuncu yerine: **Zincir Sayacı** *(örn. 14 Kelime)*, ortada **Süre** *(her doğru kelimede yeşil `+4s` efektiyle uzar)* ve sağda **En İyi Rekorun**.
* **Jokerler AÇIK:** Antreman modunda da oyuncular joker kullanabilir *(rakip olmadığı için tek kişilik uyumlu 3 joker olan `+5 Saniye`, `Çift Harf` ve `İpucu` aktif olur)*.
* İki alt seçenek: **Serbest Antreman** (rastgele bol komşulu kelime) ve **Günün Kelimesi** (o gün herkesin aynı kelimeden başladığı günlük yarışma).

### Arkadaş Modu Kuralı
* Arkadaş maçlarında hileli puan kasmayı önlemek için **kupa/rütbe ilerlemesi olmaz**, ancak **joker kullanımı açıktır**.

---

## 5. Maç Sonu & "Bu Ne Demek?" Ekranı
* **Sonuç Başlığı:** Kazanan / Kaybeden (veya Antreman'da "Yeni Rekor!" kutlaması), kazanılan/kaybedilen kupa puanı ve **Söz & Ustalık** rütbe ilerleme çubuğu.
* **Maçın Kelime Zinciri (İnteraktif):**
  * Maçta kurulan tüm kelimeler (`HAVA → HALA → HATA → ...`) dokunulabilir şeritler olarak listelenir.
  * **Herhangi bir kelimeye dokununca** alttan şık bir parşömen kartı (**"Bu Ne Demek?"**) açılır ve kelimenin **TDK anlamı** gösterilir.
* **Alt Aksiyonlar:**
  * *Hızlı Mod:* **"Yeni Maç"** | **"Ana Menü"**
  * *Arkadaş Modu:* **"Rövanş (Tekrar Oyna)"** *(yeni kod gerekmeden aynı odada anında yeni el)* | **"Odadan Çık"**
  * *Antreman Modu:* **"Tekrar Oyna"** | **"Skorunu Paylaş"** *(WhatsApp vb.)*

---

## 6. Profil, Sıralama & Joker Çantası
* **Profil:** Kullanıcı adı & avatar düzenleme, mevcut rütbe rozeti (*Acemi → Harf Avcısı → Sözcük Kurdu → Dilbaz → Kelam Ustası → Söz Üstadı → Efsane Lügat*) ve rütbe yolu görünümü.
* **İstatistikler:** Toplam Maç, Galibiyet Sayısı & Oranı, En Uzun Zincir, Antreman Rekoru, Keşfedilen Kelime Sayısı.
* **Joker Çantası:** 5 jokerin güncel adetleri, kısa kuralları ve **"Reklam İzle → Rastgele +1 Joker Kazan"** butonu.
* **Sıralama Sekmesi:** Haftalık / Genel Kupa Sıralaması ve **Günün Kelimesi** en uzun zincir listesi.

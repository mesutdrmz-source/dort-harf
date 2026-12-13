/// Structured Turkish legal texts for in-app viewing and store review compliance.
class LegalSection {
  const LegalSection({required this.heading, required this.body});

  final String heading;
  final String body;
}

class LegalTexts {
  LegalTexts._();

  static const String lastUpdated = '13 Aralık 2026';
  static const String appName = 'Dört Harf: Kelime Zinciri';
  static const String supportEmail = 'destek@dortharf.app';

  static const List<LegalSection> privacyPolicy = [
    LegalSection(
      heading: '1. Genel Bilgilendirme',
      body:
          '$appName uygulaması, 6698 sayılı Kişisel Verilerin Korunması Kanunu (KVKK) ve Avrupa Birliği Genel Veri Koruma Tüzüğü (GDPR) ilkelerine uygun olarak kullanıcı gizliliğine önem verir. Bu politika; uygulamayı kullandığınızda hangi verilerin işlendiğini, neden kullanıldığını ve haklarınızı açıklar.',
    ),
    LegalSection(
      heading: '2. Toplanan Veriler',
      body:
          '• Profil ve Oyun Verileri: Seçtiğiniz kullanıcı adı, avatar tercihi, anonim oyuncu kimliği, kupa sayısı, rütbe, galibiyet/maç istatistikleri, kelime zinciri rekorları, joker envanteri ve Oyun Akçesi bakiyesi.\n'
          '• Hesap Bağlama (İsteğe Bağlı): İlerlemenizi yedeklemek için Google veya Apple hesabınızı bağlarsanız, yalnızca kimlik doğrulama sağlayıcısının ilettiği kimlik bilgisi ve e-posta adresi işlenir.\n'
          '• Reklam ve Satın Alma Verileri: Ödüllü reklam gösterimi için Google AdMob, uygulama içi Oyun Akçesi paketleri için RevenueCat ve ilgili uygulama mağazası (Google Play / App Store) tarafından işlem doğrulama verileri işlenir. Ödeme kartı bilgileriniz tarafımızca görülmez ve saklanmaz.',
    ),
    LegalSection(
      heading: '3. Verilerin Kullanım Amaçları',
      body:
          'Toplanan veriler yalnızca; çok oyunculu maç eşleştirme, liderlik tablolarını (Genel, Haftalık, Günün Kelimesi) oluşturma, joker ve Oyun Akçesi işlemlerini sunucu tarafında doğrulama, cihaz değişikliğinde ilerlemeyi koruma ve uygulama performansını iyileştirme amaçlarıyla kullanılır.',
    ),
    LegalSection(
      heading: '4. Üçüncü Taraf Hizmet Sağlayıcılar',
      body:
          '• Supabase (Veritabanı ve kimlik doğrulama altyapısı)\n'
          '• Google AdMob (İsteğe bağlı ödüllü reklamlar ve sunucu taraflı ödül doğrulama)\n'
          '• RevenueCat (Uygulama içi satın alma doğrulama)\n'
          'Bu sağlayıcılar verileri kendi gizlilik politikaları ve güvenlik standartları çerçevesinde işler.',
    ),
    LegalSection(
      heading: '5. Veri Saklama ve Hesap Silme Hakkı',
      body:
          'Hesabınızı ve tüm ilişkili oyun/bulut verilerinizi dilediğiniz zaman uygulama içindeki "Profil → Hesabı ve Verileri Sil" seçeneğinden tek dokunuşla kalıcı olarak silebilirsiniz. Silme işlemi sonrasında liderlik tablosu kayıtlarınız, profiliniz ve envanteriniz geri döndürülemez biçimde kaldırılır.',
    ),
    LegalSection(
      heading: '6. İletişim',
      body:
          'Gizlilik politikası veya kişisel verilerinizle ilgili her türlü soru ve talebiniz için bize $supportEmail adresinden ulaşabilirsiniz.',
    ),
  ];

  static const List<LegalSection> termsOfService = [
    LegalSection(
      heading: '1. Kabul ve Kapsam',
      body:
          '$appName uygulamasını indirerek veya kullanarak bu Kullanım Koşullarını kabul etmiş sayılırsınız. Uygulama, Türkçe 4 harfli kelime türetme ve çok oyunculu kelime zinciri deneyimi sunar.',
    ),
    LegalSection(
      heading: '2. Adil Oyun ve Kullanım Kuralları',
      body:
          '• Online maçlarda otomatik bot, üçüncü taraf hile yazılımı veya sunucu manipülasyonu kullanmak yasaktır.\n'
          '• Hakaret, nefret söylemi veya uygunsuz ifadeler içeren kullanıcı adları önceden bildirim yapılmaksızın sıfırlanabilir.\n'
          '• Kelime geçerliliği, uygulama ve sunucu içerisine gömülü Türk Dil Kurumu (TDK) Güncel Türkçe Sözlük 4 harfli kelime listesine göre belirlenir.',
    ),
    LegalSection(
      heading: '3. Oyun Akçesi, Jokerler ve Uygulama İçi Satın Alımlar',
      body:
          '• Oyun Akçesi ve jokerler yalnızca $appName içinde kullanılabilen sanal dijital öğelerdir; gerçek para karşılığı yoktur, nakde çevrilemez veya başka hesaplara aktarılamaz.\n'
          '• Uygulama içi satın alımlar Google Play veya Apple App Store ödeme altyapısı üzerinden gerçekleşir ve iade talepleri ilgili mağazanın iade politikasına tabidir.\n'
          '• Dengeli oyun deneyimi amacıyla her maçta en fazla 3 joker seçilebilir ve her joker maç başına en fazla 1 kez kullanılabilir.',
    ),
    LegalSection(
      heading: '4. Fikri Mülkiyet ve Sorumluluk',
      body:
          'Uygulamanın tasarımı, görselleri, ses efektleri ve yazılım kodları geliştiriciye aittir. Uygulama "olduğu gibi" sunulur; internet kesintisi veya cihaz kaynaklı bağlantı kopmalarından doğan maç sonuçlarından geliştirici sorumlu tutulamaz.',
    ),
    LegalSection(
      heading: '5. Değişiklikler ve İletişim',
      body:
          'Bu koşullar gerektiğinde güncellenebilir. Güncel metin her zaman uygulama içi Profil sekmesinden erişilebilir. Destek ve bildirimler için: $supportEmail.',
    ),
  ];
}

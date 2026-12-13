/// Türkçe Sesli Asistan servis katmanı.
///
/// Faz 3'te seçilecek yüksek kaliteli Türkçe TTS/STT motoru bu arayüz
/// üzerinden bağlanır; arayüz katmanı (`ekranlar/`) doğrudan ses motoru
/// detaylarını bilmez.
class SesAsistaniServisi {
  SesAsistaniServisi._();
  static final SesAsistaniServisi ornek = SesAsistaniServisi._();

  String sonOkunanMetin = '';

  /// Kullanıcıya bilgilendirici metni sesli olarak okur (ve ekrana alt yazı sağlar).
  Future<void> sesliOku(String metin, {double hiz = 1.0}) async {
    sonOkunanMetin = metin;
    // Faz 3'te platform neural TTS / harici ses motoru buraya bağlanacaktır.
  }
}

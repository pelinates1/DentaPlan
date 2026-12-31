# Prompt 10 – Hasta Profil Ekranı ve Üst Bar Tema Geçişi

```text
Şimdi Hasta için Profil ekranını ve tüm ana ekranlarda ortak olacak üst bar tema geçişini yapalım.

Tüm ana sayfalardaki üst barda (solda diş logosu ve DentaPlan) sağ taraftaki Bildirimler ikonunun hemen yanına koyu ve açık tema arasında anlık geçiş sağlayan Ay / Güneş ikonu ekleyelim.

Profil ekranı sade bir menü yapısında olsun. En üstteki kimlik kartında kullanıcı avatarı, ad soyad ve e-posta yer alsın; avatar üzerinden cihazdan profil fotoğrafı eklenip değiştirilebilsin veya kaldırılabilsin. Altında dört temiz menü satırı (Kişisel Bilgiler, Tıbbi Özgeçmiş, Randevularım, Şifre Sıfırlama) ve en altta onay pencereli "Güvenli Çıkış Yap" butonu bulunsun.

Her alt sayfanın sol üstünde yanında yazı olmadan sadece geri oku ve sayfa başlığı yer alsın.
- Kişisel Bilgiler'de Ad Soyad, 11 haneli doğrulamalı Telefon ve salt okunur E-posta alanları olsun.
- Tıbbi Özgeçmiş'te zorunlu olmayan alanların yanında "(opsiyonel)" etiketi bulunsun: Kan Grubu, Alerjiler, Kronik Hastalıklar ile ayrı ayrı Acil Durum Kişisi Ad Soyad ve 11 haneli doğrulamalı Acil Durum Telefonu yer alsın.
- Randevularım'da "Yaklaşan" ve "Geçmiş" sekmeleri bulunsun. Onaylandı durumundaki randevular iptal edilemesin; Onay Bekliyor durumundaki randevular ise randevu saatine en fazla 1 gün (24 saat) kalana kadar iptal edilebilsin. 24 saatten az kaldıysa sol tarafta Onay Bekliyor rozeti ve hemen altında parantez içinde "(Son 24 saat — iptal edilemez)" yazsın. Geçmiş sekmesinde sadece randevu bilgileri ile Tamamlandı, İptal Edildi, Gelmedi veya Randevu saatiniz geçti durumları görünsün.
- Şifre Sıfırlama'da Supabase Auth üzerinden kayıtlı e-postaya her istekte tek kullanımlık 6 haneli doğrulama kodu gönderilsin; kullanıcı bu kodu ve kurallara uygun yeni şifresini (8+ karakter, 1 büyük harf, 1 rakam) girerek şifresini güncelleyebilsin. Eski şifreyle aynı şifre girilirse uyarı verilsin.

Fotoğraf ekleme/kaldırma, profil kaydetme ve şifre güncelleme işlemlerinden sonra kullanıcı bulunduğu sayfada sabit kalsın; uygulama genelindeki tüm uyarı şeritleri de birkaç saniye göründükten sonra otomatik kapansın.
```

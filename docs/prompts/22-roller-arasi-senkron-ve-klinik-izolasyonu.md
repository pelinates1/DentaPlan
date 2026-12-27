# Prompt 22 – Roller Arası Randevu Süresi, Hasta İzolasyonu ve Klinik Bazlı Yetki Kuralları

```text
Tüm roller arasındaki iş kurallarını ve klinik güvenliğini uçtan uca uyumlu hale getirelim.

Randevular için tüm rollerde geçerli 1 saatlik katılım süresi kuralı olsun: randevu saatinden itibaren 1 saat içinde randevu tüm ekranlarda aktif kalsın. 1 saat geçtiği halde hasta gelmemiş ve randevu tamamlanmamışsa; Hasta Ana Sayfası'ndaki bugünkü randevu listesinden ve önceki seansa ait bakım notu eşiğinden otomatik kalksın, Hasta Profili > Randevularım ekranında "Randevu saatiniz geçti", Diş Hekimi Ana Sayfa ve Randevular ekranlarında "Randevuya Gelmedi" (tamamlama butonu kapalı), Sekreter Randevu Onayı ekranında ise "Randevu saati geçti" (onay butonu kilitli) olarak gösterilsin.

Diş Hekimi ekranlarında hasta gizliliği ve klinik akış kuralları korunsun: her diş hekimi Tedaviler ekranında yalnızca kendisinden randevusu veya tedavi planı bulunan hastaları görsün ve bir hastaya yeni tedavi planı oluşturabilmek için o hastanın ilgili hekimde en az bir onaylı veya tamamlanmış muayenesinin bulunması zorunlu olsun.

Her kliniğin kendi Sekreteri ve kendi Klinik Müdürü olacağı için hem arayüzde hem de Supabase veritabanı güvenlik kuralları ile sunucu fonksiyonlarında klinik bazlı izolasyon uygulansın: Sekreter yalnızca kendi kliniğinin bugünkü randevularını ve ödemelerini yönetebilsin; Klinik Müdürü de yalnızca kendi kliniğinin raporlarını, 12 aylık gelirini, bekleyen alacaklarını (Sekreter'deki Ödeme Bekleyenler tutarıyla birebir uyumlu olacak şekilde), son 7 günlük denetim kayıtlarını ve kendi kliniğinin personelini görüntüleyip yönetebilsin. Ayrıca bu 1 saatlik randevu süresi kuralı otomatik birim testlerine de eklensin.
```

# Odak: Vercel + Supabase kurulumu (telefon, tablet, bilgisayar)

## 1. Supabase (kuruldu)
Proje, tablolar, güvenlik kuralları ve Apple Takvim fonksiyonu hazır, `config.js` içinde anahtarlar var. Yapman gereken tek şey: siteyi yayına alınca adresini Supabase'de **Authentication → URL Configuration** bölümüne Site URL ve Redirect URL olarak eklemek.
Google ile giriş istersen **Authentication → Providers → Google** bölümünde kendi Client ID/Secret bilgilerini gir.

## 2. Siteyi yayına al
Klasör düz statik bir site, build gerekmez. Vercel, Netlify ya da Cloudflare Pages'e sürükle-bırak yükleyebilirsin. Vercel için klasörde `npx vercel --prod` yeter.

## 3. Kullanım
- Telefon/tablet: siteyi aç, tarayıcının **Ana Ekrana Ekle** seçeneğiyle uygulama gibi kur.
- Aynı e-postayla giriş yapınca tüm cihazlarda aynı veriler görünür.
- Bu cihazda daha önce kaydettiğin seanslar ilk girişte hesabına otomatik aktarılır.
- Apple Takvim: sağ üstte hesap butonu → **Apple Takvim'e abone ol** (takvim adresi Supabase'de çalışır, ayrı sunucu gerekmez). iPhone/Mac'te açılan pencerede onayla. Yeni seanslar yaklaşık 15 dakika içinde takvime düşer.

## Notlar
- Çevrimdışıyken kayıtlar cihazda bekler, bağlantı gelince sunucuya gider.
- iPhone'da ekran kilitlenince tarayıcı sesi durdurabilir; zamanlayıcı çalışırken ekran uyanık tutulur.
- "Ortak" sekmesi, bu Supabase projesine kayıtlı herkesin toplam sürelerini gösterir. Kapalı bir grup istiyorsan kayıtları (Authentication → Sign In) sınırla.
- Anahtar yoksa uygulama yerel modda çalışır (veri yalnızca o cihazda).

## Giriş ve gruplar (isim + şifre)
- Giriş yalnızca kullanıcı adı ve şifre ile yapılır. `signup` Edge Function'ı isimden sahte bir e-posta türetip onaylı hesap açar (kaynak: `supabase/functions/signup/index.ts`).
- Gruplar `create_group`, `join_group`, `leave_group`, `my_groups`, `group_totals` SQL fonksiyonlarıyla çalışır; tablolara doğrudan erişim kapalıdır.
- Şifre sıfırlama yoktur (e-posta olmadığı için). Şifreyi unutan yeni isimle kayıt olur.

## Yönetici sayfası
`admin.html` (sitenin `/admin.html` adresi) kayıtlı herkesi, kayıt/son giriş tarihini ve çalışma sürelerini gösterir. Giriş, yalnızca sahibinin bildiği bir yönetici anahtarıyla yapılır. Anahtarın SHA-256 özeti veritabanında (`admin_secret`) durur, anahtarın kendisi kodda yoktur. Veriyi `admin_overview(p_key)` fonksiyonu verir. Yanlış anahtarda hata döner ve 1,5 sn bekletir.

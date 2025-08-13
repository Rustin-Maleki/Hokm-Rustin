
# حکم راستین (Flutter – آمادهٔ بیلد خودکار APK)

این نسخه طوری آماده شده که بدون نصب ابزار روی سیستم شما، فقط با آپلود در GitHub، **خودکار APK آمادهٔ نصب** بسازه.

## ساخت خودکار APK با GitHub Actions (پیشنهادی)
1. یک ریپوی جدید در GitHub بسازید و محتوای همین پوشه را Push کنید.
2. به تب **Actions** بروید؛ اولین workflow به نام *Android APK (Flutter)* نمایان است.
3. روی **Run workflow** بزنید تا بیلد شروع شود.
4. بعد از اتمام، از تب **Summary**، بخش **Artifacts**، فایل `hokm-rastin-apk` را دانلود کنید (داخلش `app-release.apk` است).

> نکته: آدرس سرور را می‌توانید با رفتن به **Settings → Variables → Actions → New repository variable**
> و ساخت متغیر `SERVER_URL` مثل `http://YOUR_SERVER_IP:4000` تنظیم کنید.
> در غیر این صورت مقدار پیش‌فرض داخل وُرک‌فلو استفاده می‌شود.

## اجرای محلی (اختیاری)
- باید Flutter را نصب داشته باشید، سپس:
```bash
flutter pub get
flutter run -d android
# یا بیلد مستقیم APK:
flutter build apk --release --dart-define=SERVER_URL=http://YOUR_SERVER_IP:4000
```

## اتصال به سرور
- این کلاینت به همان سرور Node.js/Socket.IO شما وصل می‌شود.
- مقدار پیش‌فرض روی شبیه‌ساز `http://10.0.2.2:4000` است؛ برای گوشی واقعی، IP سیستم خودتان را جایگزین کنید.

## پوشه‌ها
- `lib/main.dart` کل UI و منطق اتصال را دارد.
- `.github/workflows/android-apk.yml` بیلد خودکار را انجام می‌دهد.

پس از گرفتن APK اگر هر ایرادی دیدید، به من بگویید تا اصلاح کنم.

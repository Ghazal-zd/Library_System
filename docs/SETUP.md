# دليل التشغيل / Setup guide

## 1. المتطلبات

| الأداة | الإصدار الموصى به |
|---|---|
| PHP | 8.2 أو أحدث مع الإضافات `pdo_mysql`, `mbstring`, `openssl`, `fileinfo` |
| Composer | 2.x |
| Flutter SDK | 3.24+ (يفضل أحدث إصدار مستقر) |
| Android Studio / SDK | لبناء APK أو تشغيل المحاكي |
| MySQL / Laragon | MySQL 8 أو MariaDB داخل Laragon — هو قاعدة البيانات الرسمية للمشروع |

> تحقق من البيئة بالأمر `flutter doctor` قبل المتابعة.

---

## 2. إعداد الواجهة الخلفية (Laravel)

من مجلد المشروع الجذري:

```bash
composer install
```

### 2.1 ملف البيئة

```bash
copy .env.example .env
php artisan key:generate
```

قيم مهمة داخل `.env`:

```dotenv
APP_URL=http://127.0.0.1:8000
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=library_system
DB_USERNAME=root
DB_PASSWORD=
```

> **قبل الترحيل:** شغّل MySQL من Laragon وأنشئ قاعدة بيانات فارغة باسم `library_system`
> (من Laragon أو phpMyAdmin). إن كان منفذ MySQL أو كلمة مرور `root` مختلفين، عدّلهما في `.env`.
> المشروع يستخدم MySQL دائماً؛ SQLite غير مدعوم كقاعدة رسمية.

### 2.2 قاعدة البيانات والبيانات التجريبية

```bash
php artisan migrate:fresh --seed
```

ينتج عن ذلك:
- 7 فئات (رواية، تاريخ، علوم، تقنية، أطفال، تنمية بشرية، فلسفة).
- 18 كتاباً ببيانات عربية وأسعار إعارة يومية.
- 4 مستخدمين (مدير + 3 مستعيرين) و4 طلبات بحالات مختلفة.

### 2.3 تشغيل الخادم

```bash
php artisan serve
# http://127.0.0.1:8000
```

تحقق سريع:

```bash
curl http://127.0.0.1:8000/api/health
# {"status":"ok"}
```

### 2.4 الجدولة (تنبيهات الإرجاع)

تنبيهات موعد الإرجاع تُنشأ عبر أمر:

```bash
php artisan library:due-reminders
```

وهو مجدول يومياً الساعة 08:00 في `routes/console.php`. لتشغيل المجدول محلياً:

```bash
php artisan schedule:work
```

---

## 3. إعداد تطبيق Flutter

> **مهم — قبل فتح Android Studio:**
> مجلد المشروع الجذري هو مشروع **Laravel**، وتطبيق Flutter موجود في المجلد الفرعي **`mobile_app`**.
> إذا فتحت المجلد الجذري في Android Studio ستظهر رسالة «هذا ليس مشروع Flutter».
> افتح مجلد **`mobile_app`** نفسه (الذي يحتوي `pubspec.yaml`) وليس مجلد `Library Project`.

```bash
cd mobile_app
flutter pub get
```

### 3.0 التشغيل من Android Studio (Run)

1. `File → Open…` واختر المسار: `D:\Mobile Project\Library Project\mobile_app`
2. انتظر انتهاء `Gradle Sync` ثم `flutter pub get` (يحدث تلقائياً).
3. تأكد من تفعيل إضافتي **Flutter** و**Dart** في `Settings → Plugins`.
4. من الشريط العلوي اختر الجهاز: محاكي `Pixel_4` أو جهاز موصول، ثم اضغط **Run ▶**.
5. شغّل الخادم في الطرفية قبل التشغيل:
   ```bash
   cd "D:\Mobile Project\Library Project"
   php artisan serve --host=127.0.0.1 --port=8000
   ```
6. إن كان الجهاز موصولاً بالـ USB (محاكي أو هاتف) نفّذ مرة واحدة بعد كل وصل:
   ```bash
   adb reverse tcp:8000 tcp:8000
   ```
   إعداد التشغيل المحفوظ يستخدم `API_BASE_URL=http://127.0.0.1:8000/api` مع هذا الأمر،
   فيعمل على المحاكي والهاتف دون تغيير أي شيء.

> إذا ظهرت في Android Studio إعدادات تشغيل باسم `main.dart` فهي جاهزة مسبقاً في المشروع.

### 3.1 تحديد عنوان الـ API

| بيئة التشغيل | العنوان الافتراضي |
|---|---|
| محاكي Android | `http://10.0.2.2:8000/api` (تلقائياً) |
| Windows / iOS Simulator / Web | `http://127.0.0.1:8000/api` (تلقائياً) |
| جهاز حقيقي على نفس الشبكة | مرّر عنوان جهازك يدوياً |

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api
```

> على جهاز حقيقي شغّل الخادم على كل الواجهات:
> `php artisan serve --host=0.0.0.0 --port=8000`
> وتأكد من السماح للمنفذ 8000 في جدار الحماية.

**الطريقة الأسهل لجهاز موصول بالـ USB (نفس جهاز الحاسوب):** لا تحتاج LAN ولا جدار حماية:

```bash
adb reverse tcp:8000 tcp:8000
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api
```

> يُعاد تنفيذ `adb reverse` بعد كل فصل/وصل للجهاز.
> إعداد التشغيل `main.dart` المحفوظ في `.idea/runConfigurations` يحتوي هذا الـ dart-define مسبقاً، لذا يكفي الضغط على Run ▶.

### 3.2 التشغيل

```bash
flutter run
```

### 3.3 بناء نسخة الإصدار

```bash
# APK
flutter build apk --release

# App Bundle للنشر على Google Play
flutter build appbundle --release

# نسخة ويب (اختياري للعرض أثناء المناقشة)
flutter build web --release
```

أضف `--dart-define=API_BASE_URL=...` عند البناء إذا كان الخادم على عنوان غير محلي.

### 3.4 الفحص والاختبارات

```bash
flutter analyze
flutter test
```

---

## 4. الحسابات التجريبية

| الدور | الهاتف | كلمة المرور |
|---|---|---|
| مدير المكتبة | `0999999999` | `123456` |
| مستعير | `0988888888` | `123456` |
| مستعير | `0977777777` | `123456` |
| مستعير | `0966666666` | `123456` |

شاشة تسجيل الدخول تحتوي بطاقتين للتعبة السريعة (مدير/مستعير) لتسهيل العرض أثناء المناقشة.

---

## 5. استكشاف الأخطاء

| المشكلة | السبب والحل |
|---|---|
| `Connection refused` في التطبيق | الخادم غير مشغّل، أو استخدمت `127.0.0.1` داخل محاكي Android — استخدم `10.0.2.2`. |
| `SQLSTATE[HY000] [1049] Unknown database 'library_system'` | القاعدة غير موجودة — أنشئها من Laragon/phpMyAdmin ثم أعد `php artisan migrate:fresh --seed`. |
| `Access denied for user 'root'@'localhost'` | كلمة مرور أو منفذ MySQL مختلفان — عدّل `DB_PASSWORD`/`DB_PORT` في `.env` ثم `php artisan config:clear`. |
| `could not find driver` | إضافة `pdo_mysql` غير مفعّلة في PHP — فعّلها من `php.ini` أو استخدم PHP المرفق مع Laragon. |
| `CORS` في نسخة الويب | `config/cors.php` يسمح حالياً بكل المصادر؛ أعد تشغيل `php artisan config:clear` بعد تعديله. |
| `419`/`401` | انتهت صلاحية التوكن — سجّل الخروج ثم الدخول مجدداً. |
| `لا توجد كتب` | لم تُشغّل الـ seeder: `php artisan migrate:fresh --seed`. |
| خطأ صلاحيات على Windows | شغّل الطرفية كمسؤول أو تأكد من صلاحية الكتابة على `storage/` و`bootstrap/cache`. |
| `Cleartext HTTP not permitted` على Android | مضاف `android:usesCleartextTraffic="true"` في `mobile_app/android/app/src/main/AndroidManifest.xml` (للتطوير فقط). |
| Android Studio يقول «not a Flutter project» | تقوم بفتح المجلد الجذري (Laravel). افتح `mobile_app` بدلاً منه — انظر القسم 3.0. |
| `Could not find Ninja on PATH or in SDK CMake bin folders` | `ninja.exe` غير موجود في `Sdk\cmake\<version>\bin`. انسخه من `...\CMake\Ninja\ninja.exe` أو أضف مجلده إلى `PATH` ثم أعد تشغيل Android Studio. |
| فشل تحميل مكتبات `dl.google.com` | الشبكة تحجب مستودع جوجل؛ المشروع مضبوط ليجرب مرآة `maven.aliyun.com/repository/google` أولاً. |
| `Read timed out` أثناء تنزيل محرّك Flutter (~180MB) | المهلات مرفوعة في `android/gradle.properties` (`socketTimeout=600000`). أعد المحاولة، أو نزّل الملف مرة واحدة وضعه في مخزن Maven المحلي (انظر السطر التالي). |
| البناء يتوقف طويلاً عند `:app:compileDebugKotlin` على الهاتف | ملف محرّك Flutter للـ ARM (`arm64_v8a_debug`) لم يُنزَّل كاملاً. نزّله من `https://storage.googleapis.com/download.flutter.io/io/flutter/arm64_v8a_debug/1.0.0-<engine-hash>/…jar` وضعه في `%USERPROFILE%\.m2\repository\io\flutter\arm64_v8a_debug\…` مع ملف `.pom`؛ المشروع يقرأ من `mavenLocal()` أولاً في `android/build.gradle.kts`. |
| تغييرات `.env` لا تُطبَّق | `php artisan config:clear` |

---

## 6. إعادة تعيين كل شيء

```bash
# خلفية
php artisan migrate:fresh --seed
php artisan storage:link      # اختياري

# تطبيق
cd mobile_app
flutter clean && flutter pub get
```

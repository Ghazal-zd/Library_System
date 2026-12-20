# البنية التقنية / Architecture

## 1. نظرة عامة

```
┌───────────────────────────── Flutter app (mobile_app) ─────────────────────────────┐
│  Screens (Material 3, RTL/LTR)                                                     │
│      ▲ watch                     │ actions                                        │
│  Providers (ChangeNotifier)  ────┘                                                │
│      ▲                                                                             │
│  Services (Dio)  ── HTTP/JSON ──►  Laravel API (routes/api.php)                    │
└────────────────────────────────────────────────────────────────────────────────────┘
                                         │
                             Controllers + Resources + Sanctum
                                         │
                                   Eloquent Models
                                         │
                                   MySQL 8 (Laragon)
```

فصل واضح للطبقات: الواجهة لا تعرف شيئاً عن `Dio` مباشرة، والـ Provider لا يعرف شكل JSON — كل التحويل يتم في `Services` و`Models`.

## 2. الواجهة الخلفية

### 2.1 قاعدة البيانات

| الجدول | الحقول المهمة | ملاحظات |
|---|---|---|
| `users` | `id`, `full_name`, `phone` (فريد), `password`, `role` (`manager`/`borrower`) | الهاتف هو اسم الدخول |
| `book_types` | `id`, `name` | فئات الكتب |
| `books` | `title`, `author`, `book_type_id`, `quantity`, `daily_price`, `description` | `quantity` هو المخزون الحالي |
| `favorites` | `user_id`, `book_id` | فريد لكل زوج (مستخدم، كتاب) |
| `orders` | `user_id`, `status`, `payment_status`, `payment_method`, `order_date`, `total_amount`, `delivery_address`, `delivery_phone` | فهرس `(status, order_date)` |
| `order_items` | `order_id`, `book_id`, `quantity`, `borrow_date`, `due_date`, `actual_return_date`, `daily_price`, `item_total` | السعر يُثبَّت وقت الطلب |
| `notifications` | `user_id`, `order_id`, `order_item_id`, `message`, `type`, `data` (JSON), `read_at` | فهرس `(user_id, read_at)` |
| `personal_access_tokens` | توكنات Sanctum | |

قيود السلامة: `restrictOnDelete` على الكتب والطلبات (لا يُحذف كتاب له طلبات)، و`cascadeOnDelete` على عناصر الطلب والإشعارات.

### 2.2 طبقة الـ API

- `routes/api.php` — كل المسارات، مقسّمة إلى: عامة (auth, books read-only)، محمية بـ `auth:sanctum`، ومحمية بالدور `role:manager`.
- `app/Http/Resources` — تُخفّي بنية الجداول وتضمن شكل JSON ثابتاً (`book_type`, `is_favorite`, `days_remaining` المحسوب...).
- `app/Http/Middleware/EnsureRole.php` — مسجّل كـ `role` في `bootstrap/app.php`.
- `app/Services/NotificationService.php` + `app/Console/Commands/SendDueReminders.php` — يبحثان عن عناصر بحالة `active` وينشئان إشعارات `due_soon` / `due_today` / `overdue` مرة واحدة لكل حالة؛ مجدول يومياً 08:00.

### 2.3 قواعد العمل في `OrderService`

```
إنشاء الطلب: pending  →  total = Σ daily_price × qty × days
pending  → approved  : بدون تغيير على المخزون
approved → active    : خصم quantity من كل كتاب داخل transaction + lockForUpdate
active   → completed : إعادة quantity + actual_return_date
```

كل تغيير حالة أو دفع يُسجَّل في إشعار للمستعير، وكل طلب جديد يولّد إشعاراً لكل مدير. أما عناصر الطلب فيديرها المدير عبر `OrderItemController` مع إعادة حساب `total_amount` تلقائياً. `OrderController` يستدعي `OrderService` فقط.

## 3. تطبيق Flutter

### 3.1 الطبقات

| المجلد | المسؤولية |
|---|---|
| `core/config` | عنوان الـ API حسب المنصة |
| `core/network` | `ApiClient` (Dio + interceptor للتوكن + تحويل الأخطاء إلى `ApiException`) |
| `core/storage` | `shared_preferences` للتوكن والمستخدم واللغة |
| `core/router` | `go_router` مع `StatefulShellRoute` للتبويبات و`redirect` حسب حالة الدخول والدور |
| `core/theme` | ألوان، خطوط، أنماط الحقول والأزرار (Material 3) |
| `core/utils` | تنسيق الأرقام/التواريخ، ألوان وأيقونات الحالات |
| `models` | تحويل JSON إلى كائنات مع `fromJson` / helpers |
| `services` | استدعاءات الـ API المُصنّفة (auth, books, orders, favorites, notifications, reports) |
| `providers` | حالة التطبيق: جلسة، كتالوج، سلة، طلبات، إشعارات، تقارير، لغة |
| `screens` | شاشات حسب الدور + مجلد `shell` للتبويبات |
| `widgets` | مكوّنات قابلة لإعادة الاستخدام (غلاف كتاب، بطاقة طلب، مخطط أعمدة...) |
| `l10n` | قاموس ar/en + `BuildContext.tr` |

### 3.2 إدارة الحالة

- `AuthProvider` يملك حالة `unknown/authenticated/unauthenticated` وهو `refreshListenable` للراوتر؛ أي تغيير في الجلسة يعيد التوجيه تلقائياً.
- `CatalogProvider` يحتفظ بالفلاتر (بحث، فئة، ترتيب، توفر) والصفحات والبيانات، ويُعيد التحميل عند تغيّر أي فلتر.
- `CartProvider` حالة مؤقتة في الذاكرة (`CartLine` لكل كتاب مع تاريخ إرجاعه)، تُفرَّغ بعد نجاح الطلب.
- `FavoritesProvider` يحتفظ بمجموعة معرّفات للتحقق السريع `isFavorite()` في كل الشاشات.
- `LocaleProvider` يحفظ اللغة في التخزين المحلي ويُطبّقها على `MaterialApp` فوراً (RTL/LTR).

### 3.3 التنقل والصلاحيات

```
/splash ─┬─ /login ─ /register
         └─ (توكن صالح)
              ├─ المستعير: /home /search /favorites /orders /profile
              │            + /book/:id /cart /checkout /order/:id /notifications
              └─ المدير:  /manager/dashboard /manager/books /manager/orders
                          /manager/reports /manager/profile
                          + /manager/books/form?id=…
```

`redirect` يمنع المدير من شاشات المستعير والعكس، ويمنع الوصول لأي شاشة داخلية قبل تسجيل الدخول. الحماية الحقيقية للبيانات تبقى في الـ API.

### 3.4 تجربة المستخدم

- حالات تحميل/فراغ/خطأ موحّدة في كل قائمة، مع سحب للتحديث.
- تحميل تدريجي عند الوصول لنهاية القائمة.
- تحقق فوري في النماذج (هاتف، كلمة مرور ≥ 6، حقول مطلوبة).
- تأكيد قبل الإجراءات الحساسة (حذف، إرجاع، خروج).
- رسائل نجاح/خطأ عبر `SnackBar` موحّد.
- أرقام وتواريخ مُنسّقة بـ `intl` حسب لغة الواجهة.

## 4. قرارات تصميمية

| القرار | السبب |
|---|---|
| Sanctum بدل OAuth/JWT يدوي | حل قياسي في Laravel، بسيط للتوكن في تطبيق موبايل، قابل للإلغاء لكل جهاز |
| MySQL 8 عبر Laragon | قاعدة البيانات الرسمية للفريق؛ لا يستخدم المشروع SQLite في التشغيل أو التسليم |
| تسعير يومي محسوب وقت الطلب | يمنع تغيّر الأسعار من التأثير على طلبات قديمة |
| تثبيت سعر الوحدة في `order_items` | تقارير دقيقة حتى لو تغيّر سعر الكتاب لاحقاً |
| `Provider` بدل BLoC/Riverpod | حجم المشروع لا يحتاج آلة حالة معقّدة؛ كود أقل وأسهل للشرح في المناقشة |
| ترجمة يدوية بدون codegen | لا خطوة بناء إضافية، وكل المفاتيح في ملف واحد يسهل مراجعته |
| أغلفة مُولَّدة | لا ملفات صور، حجم أقل، ومظهر متناسق مع الثيم |
| `StatefulShellRoute` | يحافظ على حالة كل تبويب (موضع التمرير، الفلاتر) عند التنقل |

## 5. اختبارات وتحقّق

- `flutter analyze` بدون أخطاء أو تحذيرات.
- `flutter test` — اختبارات وحدة للترجمة واللغة الافتراضية.
- التحقق اليدوي لرحلة كاملة: تسجيل → استعارة → موافقة → استلام → إرجاع، مع مراقبة المخزون والإشعارات والتقارير بعد كل خطوة.
- `php artisan migrate:fresh --seed` يعمل من الصفر دون أخطاء.

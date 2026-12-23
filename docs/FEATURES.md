# مطابقة المتطلبات / Requirements traceability

جدول يربط كل بند في وثيقة المشروع بمكان تنفيذه الفعلي في الكود، لتسهيل المراجعة والمناقشة.

## 1. الوظائف الأساسية

| # | المتطلب | التنفيذ | الملفات |
|---|---|---|---|
| 1 | تسجيل حساب جديد **برقم الهاتف** | `POST /auth/register` يتحقق من تفرد `phone` ويُنشئ توكن Sanctum، وشاشة تسجيل بمدقق رقم هاتف | `app/Http/Controllers/Api/AuthController.php` · `mobile_app/lib/screens/auth/register_screen.dart` · `lib/providers/auth_provider.dart` |
| 2 | تسجيل الدخول برقم الهاتف | `POST /auth/login` بمقارنة `Hash::check` وإرجاع توكن + مستخدم | `AuthController.php` · `screens/auth/login_screen.dart` · `services/auth_service.dart` |
| 3 | إضافة المدير للكتب (العنوان، الفئة، المؤلف، الكمية، السعر، الوصف) | نموذج إضافة/تعديل كتاب مع قائمة فئات من الـ API وقواعد تحقق كاملة | `app/Http/Controllers/BookController.php` · `screens/manager/book_form_screen.dart` |
| 4 | تصفح الكتب المتوفرة حسب الفئة | تبويبات فئات في الرئيسية وشاشة البحث (`book_type_id`, `in_stock`) | `BookController@ListOfBooks` · `screens/home/home_screen.dart` · `screens/search/search_screen.dart` |
| 5 | البحث حسب **العنوان أو الفئة** | بحث واحد يغطي `title` و`author` واسم الفئة عبر `orWhereHas`، مع تأخير 380ms لمنع الطلبات الزائدة | `BookController@ListOfBooks` · `providers/catalog_provider.dart` |
| 6 | عرض تفاصيل الكتاب | صفحة تفاصيل بغلاف مُولَّد، السعر اليومي، المخزون، الوصف، المفضلة، وزر الاستعارة | `screens/books/book_details_screen.dart` · `widgets/book_cover.dart` |
| 7 | طلب استعارة مع تحديد **تاريخ إرجاع لكل كتاب** | سلة تحتفظ بتاريخ إرجاع مستقل لكل سطر، ويُرسَل `items[].due_date` إلى الـ API | `providers/cart_provider.dart` · `screens/cart/cart_screen.dart` · `screens/cart/checkout_screen.dart` · `OrderController@createOrder` |
| 8 | حالات الطلب: قيد التحضير / تم الإرسال / مستلمة | `pending` ← `approved` ← `active` مع مخطط زمني (Timeline) وشرائح حالة ملوّنة | `models/borrow_order.dart` · `core/utils/status_helpers.dart` · `screens/orders/order_details_screen.dart` |
| 9 | تغيير الحالة من المستعير والمدير | انتقالات منفصلة: المستعير يؤكد الاستلام/الإرجاع، المدير يوافق/يرفض/يُسلّم/يُعيد | `OrderController` (`Order::canChangeStatusTo` + المستعير يؤكد الاستلام/الإرجاع فقط) |
| 10 | حالة الدفع (مدفوع/غير مدفوع) من المدير | `PATCH /orders/{id}/payment` مع زر تبديل وإشعار تلقائي | `OrderController@updatePaymentStatus` · `screens/manager/manage_orders_screen.dart` |
| 11 | خصم المخزون تلقائياً عند "تم الإرسال" | `OrderService::handOutBooks()` داخل معاملة مع `lockForUpdate` ومنع النقص (عبر `OrderController@changeOrderStatus`) | `app/Services/OrderService.php` |
| 12 | الإشعارات | طلب جديد للمدير، تغيّر حالة، حالة دفع، وتذكيرات `due_soon` / `due_today` / `overdue` (أمر مجدول يومي) مع عدّاد غير المقروء | `app/Models/Notification.php` · `app/Services/NotificationService.php` · `Api/NotificationController.php` · `app/Console/Commands/SendDueReminders.php` · `screens/notifications/notifications_screen.dart` |
| 13 | المفضلة | إضافة/إزالة/عرض + مزامنة حالة القلب في كل الشاشات | `Api/FavoriteController.php` · `providers/favorites_provider.dart` · `screens/favorites/favorites_screen.dart` |
| 14 | تقارير لفترة مختارة | تقرير الإدارة (طلبات، مستعار، إيراد، متأخرات، سلسلة زمنية، أكثر الكتب، مخزون منخفض) وتقرير المستعير (طلباته وكتبه ومصاريفه) مع اختيار 7/30/90 يوماً أو فترة مخصصة في الشاشتين | `Api/ReportController@summary` / `@me` · `screens/manager/reports_screen.dart` · `screens/profile/profile_screen.dart` · `widgets/bars_chart.dart` |

## 2. متطلبات إضافية (علامات إضافية)

| المتطلب | التنفيذ |
|---|---|
| **دعم لغتين** | كل النصوص عبر مفاتيح ترجمة في `l10n/app_localizations.dart` (ar/en) — لا نصوص مكتوبة داخل الواجهات |
| **RTL/LTR تلقائي** | `Directionality` يتبع `locale`، والواجهة تستخدم `EdgeInsetsDirectional`/`PositionedDirectional` و`AlignmentDirectional` لتنعكس تلقائياً |
| **تبديل اللغة فوري** | `LocaleProvider` يُخزّن الاختيار في `shared_preferences` ويُحدّث `MaterialApp` دون إعادة تشغيل |
| **تنسيق الأرقام والتواريخ حسب اللغة** | `intl` مع `DateFormat(..., languageCode)` |
| **تصميم موحّد** | Material 3، خط عربي واضح، ثيم أخضر/ذهبي، مكوّنات مشتركة |
| **معالجة الأخطاء والشبكة** | `ApiException` موحّد + رسائل خطأ عربية/إنجليزية + إعادة المحاولة + حالات فراغ |
| **تحميل تدريجي** | Pagination في الكتب، الطلبات، إدارة الكتب، الإشعارات |
| **الأمان** | كلمات مرور مُجزّأة، توكنات Sanctum، صلاحيات دور عبر Middleware `role`، وحماية الطلبات من الوصول غير المصرّح |
| **اتساق البيانات** | معاملات `DB::transaction` + `lockForUpdate` عند خصم/إرجاع المخزون، إعادة حساب مجموع الطلب بعد تعديل عناصره، قيود أوزان ومفاتيح أجنبية |

## 3. خريطة شاشات التطبيق

```
Splash
 ├─ Login ──► Register
 └─ (جلسة محفوظة) ──► حسب الدور
      ├─ المستعير: Home ─ Search ─ Favorites ─ Orders ─ Profile
      │     ├─ Book details ──► Cart ──► Checkout ──► Orders
      │     ├─ Order details (Timeline + Actions)
      │     └─ Notifications
      └─ المدير: Dashboard ─ Books ─ Orders ─ Reports ─ Profile
            ├─ Book form (add/edit)
            ├─ Order details (status + payment)
            └─ Notifications
```

## 4. نقاط التميّز القابلة للعرض أثناء المناقشة

1. **مخطط زمني للطلب** يعرض المراحل الأربع ويتلوّن حسب الحالة، مع عدّاد أيام متبقية/تأخير لكل كتاب.
2. **حساب التكلفة الحيّة** في نافذة الاستعارة: الكمية × السعر اليومي × عدد الأيام (شامل يوم الإرجاع)، ويتحدّث فور تغيير التاريخ.
3. **لوحة تحكم المدير** تجمع اليوم والمعلّق والإيراد والمتأخرات والمخزون المنخفض في شاشة واحدة.
4. **مخطط أعمدة** لنشاط الاستعارة يُبنى يدوياً بـ `CustomPainter`-free widgets (بدون مكتبات رسوم خارجية).
5. **أغلفة كتب مُولَّدة** من عنوان الكتاب (تدرّجات ثابتة حسب الحرف الأول) — لا صور أو أصول ثقيلة.
6. **إشعارات مترابطة**: كل إجراء إداري يولّد إشعاراً للمستعير والعكس، مع شارة عدد غير المقروء.
7. **رحلة مستخدم كاملة** يمكن تنفيذها في دقيقة: دخول المستعير ← استعارة ← خروج ← دخول المدير ← موافقة ← عودة للمستعير لرؤية الإشعار وتأكيد الاستلام.

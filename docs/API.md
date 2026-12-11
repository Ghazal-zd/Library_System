# توثيق الـ API / API reference

- **Base URL (محلي):** `http://127.0.0.1:8000/api`
- **Content type:** `application/json`
- **التوثيق:** `Authorization: Bearer <token>` لكل النقاط المحمية (Sanctum).

كل استجابات القوائم موحّدة:

```json
{
  "data": [ ... ],
  "meta": { "current_page": 1, "last_page": 3, "per_page": 12, "total": 30 }
}
```

كل الاستجابات المفردة داخل `data`، ما عدا تسجيل الدخول/التسجيل الذي يعيد `token` و`user` في الجذر.

أخطاء التحقق تُعاد بالشكل:

```json
{ "message": "The given data was invalid.", "errors": { "phone": ["The provided phone number or password is incorrect."] } }
```

| الرمز | المعنى |
|---|---|
| 200 / 201 | نجاح |
| 401 | توكن مفقود أو منتهٍ |
| 403 | الدور لا يملك الصلاحية (مثلاً مستعير يحاول تعديل كتاب) |
| 404 | المورد غير موجود |
| 422 | خطأ تحقق أو انتقال حالة غير مسموح |
| 429 | عدد محاولات كبير |

---

## 1. المصادقة

### `POST /auth/register`

```json
{
  "full_name": "ليان أحمد",
  "phone": "0988888888",
  "password": "123456",
  "role": "borrower"
}
```

- `role`: `borrower` (افتراضي) أو `manager`.
- الرد `201`:

```json
{
  "token": "3|xxxxxxxxxxxxxxxx",
  "user": { "id": 2, "full_name": "ليان أحمد", "phone": "0988888888", "role": "borrower", "created_at": "..." }
}
```

### `POST /auth/login`

```json
{ "phone": "0999999999", "password": "123456" }
```

الرد `200` بنفس شكل التسجيل.

### `GET /auth/me` 🔒

```json
{ "data": { "id": 1, "full_name": "سامر الحلبي", "phone": "0999999999", "role": "manager" } }
```

### `PUT /auth/profile` 🔒

كل الحقول اختيارية (`full_name`, `phone`, `password`). الرد يعيد `{ "data": user }`.

### `POST /auth/logout` 🔒

يحذف التوكن الحالي. الرد `{ "message": "Logged out successfully." }`.

---

## 2. الفئات والكتب

### `GET /book-types`

| Query | النوع | الوصف |
|---|---|---|
| `search` | string | بحث في اسم الفئة |
| `per_page` | int | 1..50 (افتراضي 15) |
| `page` | int | رقم الصفحة |

```json
{
  "data": [
    { "id": 1, "name": "رواية", "books_count": 4, "created_at": "...", "updated_at": "..." }
  ],
  "meta": { "current_page": 1, "last_page": 1, "per_page": 15, "total": 7 }
}
```

### `POST /book-types` 🔒 (مدير فقط)

Body: `{ "name": "فئة جديدة" }` → `201` مع الفئة الجديدة.

### `PUT|PATCH /book-types/{id}` 🔒 (مدير فقط)

Body: `{ "name": "اسم جديد" }` (اسم فريد). الرد `{ "data": book_type }`.

### `DELETE /book-types/{id}` 🔒 (مدير فقط)

`204 No Content`. يُرفض الحذف بـ `409` إذا كانت الفئة تحتوي كتباً.

### `GET /books`

| Query | النوع | الوصف |
|---|---|---|
| `search` | string | بحث في العنوان/المؤلف/اسم الفئة |
| `book_type_id` | int | فلترة حسب الفئة |
| `in_stock` | bool | المتوفر فقط (`quantity > 0`) |
| `available` | bool | اسم بديل لـ `in_stock` (توافق قديم) |
| `sort` | enum | `latest` (افتراضي)، `title`، `price_asc`، `price_desc` |
| `per_page` | int | 1..50 (افتراضي 12) |
| `page` | int | رقم الصفحة |

```json
{
  "data": [
    {
      "id": 3,
      "title": "مقدمة في الخوارزميات",
      "author": "توماس كورمن",
      "book_type_id": 2,
      "book_type": { "id": 2, "name": "تقنية" },
      "quantity": 5,
      "is_available": true,
      "daily_price": 1.5,
      "description": "مرجع أساسي في تحليل الخوارزميات ...",
      "is_favorite": false,
      "created_at": "2026-12-01T10:00:00+00:00",
      "updated_at": "2026-12-01T10:00:00+00:00"
    }
  ],
  "meta": { "current_page": 1, "last_page": 2, "per_page": 12, "total": 18 }
}
```

> عند إرسال التوكن تُحسب `is_favorite` لكل كتاب تلقائياً.

### `GET /books/{id}`

يعيد `{ "data": book }` أو `404`.

### `POST /books` 🔒 (مدير فقط)

```json
{
  "title": "تعلم Flutter",
  "author": "أحمد سالم",
  "book_type_id": 2,
  "quantity": 4,
  "daily_price": 2,
  "description": "دليل عملي لبناء تطبيقات الموبايل."
}
```

الرد `201` مع الكتاب الجديد.

### `PUT|PATCH /books/{id}` 🔒 (مدير فقط)

نفس حقول الإنشاء، وكلها اختيارية في التعديل الجزئي (`PATCH`). الرد `{ "data": book }`.

### `DELETE /books/{id}` 🔒 (مدير فقط)

`204 No Content`. يُرفض الحذف بـ `409` إذا كان الكتاب مرتبطاً بطلبات.

---

## 3. المفضلة

| النقطة | الوصف |
|---|---|
| `GET /favorites` 🔒 | يعيد `{ "data": [books] }` (بدون ترقيم) وكلها `is_favorite: true` |
| `POST /favorites` 🔒 | Body: `{ "book_id": 3 }` → `201 { "message": "...", "is_favorite": true }` |
| `DELETE /favorites/{bookId}` 🔒 | → `{ "message": "...", "is_favorite": false }` |

---

## 4. الطلبات

### حالات الطلب

| القيمة في API | المعنى | يمكن تعيينها بواسطة |
|---|---|---|
| `pending` | قيد التحضير | عند إنشاء الطلب |
| `approved` | تم الإرسال | المدير (يخصم المخزون) |
| `active` | مستلمة | المستعير أو المدير |
| `completed` | تم الإرجاع | المستعير أو المدير (يعيد المخزون) |
| `rejected` | مرفوض | المدير |

### `GET /orders` 🔒

| Query | الوصف |
|---|---|
| `status` | فلترة بالحالة |
| `payment_status` | `paid` / `unpaid` |
| `search` | رقم الطلب، اسم المستخدم أو هاتفه، عنوان كتاب (للمدير) |
| `from` / `to` | تاريخ الطلب (`YYYY-MM-DD`) |
| `per_page` | 1..50 |

المستعير يرى طلباته فقط؛ المدير يرى الكل.

```json
{
  "data": [
    {
      "id": 12,
      "user_id": 2,
      "user": { "id": 2, "full_name": "ليان أحمد", "phone": "0988888888", "role": "borrower" },
      "status": "approved",
      "payment_status": "unpaid",
      "payment_method": "cash",
      "order_date": "2026-12-08",
      "total_amount": 21.0,
      "delivery_address": "دمشق - المزة",
      "delivery_phone": "0988888888",
      "items": [
        {
          "id": 30,
          "book_id": 3,
          "book": { "id": 3, "title": "مقدمة في الخوارزميات", "daily_price": 1.5, "...": "..." },
          "quantity": 2,
          "borrow_date": "2026-12-08",
          "due_date": "2026-12-15",
          "actual_return_date": null,
          "daily_price": 1.5,
          "item_total": 21.0,
          "borrowed_days": 8,
          "late_days": 0,
          "fine": 0,
          "days_remaining": 7,
          "created_at": "...",
          "updated_at": "..."
        }
      ],
      "items_count": 1,
      "fine_total": 0,
      "created_at": "...",
      "updated_at": "..."
    }
  ],
  "meta": { "...": "..." }
}
```

### `POST /orders` 🔒

```json
{
  "items": [
    { "book_id": 3, "quantity": 2, "due_date": "2026-12-15" },
    { "book_id": 7, "quantity": 1, "due_date": "2026-12-20" }
  ],
  "delivery_address": "دمشق - المزة، بناء 4",
  "delivery_phone": "0988888888",
  "payment_method": "cash"
}
```

قواعد:
- `items` بين 1 و20 عنصراً، وكل `book_id` فريد.
- `due_date` اليوم أو بعده.
- الكمية المطلوبة تُتحقق من المخزون عند الإنشاء وعند الموافقة.
- يُحسب `total_amount = Σ (daily_price × quantity × عدد الأيام)` حيث الأيام = من تاريخ الطلب حتى تاريخ الإرجاع شاملاً يوم الإرجاع.
- يُنشأ إشعار لكل مدير (`order_created`).

الرد `201` مع الطلب كاملاً بحالة `pending`.

### `GET /orders/{id}` 🔒

يرفض `403` إذا لم يكن الطلب للمستخدم (والمستخدم ليس مديراً).

### `PATCH /orders/{id}/status` 🔒

```json
{ "status": "approved" }
```

الانتقالات المسموحة:

```
pending  → approved | rejected        (مدير)
approved → active | completed | rejected (مدير)
active   → completed                  (مدير)
approved → active                     (مستعير)
active   → completed                  (مستعير)
```

- `approved`: خصم الكميات من المخزون (يفشل إن لم تكفِ الكميات).
- `completed`: إعادة الكميات للمخزون وتسجيل `actual_return_date`.
- كل تغيير حالة ينشئ إشعاراً للمستعير (`order_status`).

### `PATCH /orders/{id}/payment` 🔒 (مدير فقط)

```json
{ "payment_status": "paid" }
```

ينشئ إشعار `payment_status` للمستعير.

### عناصر الطلب (مدير فقط) 🔒

| النقطة | الوصف |
|---|---|
| `GET /orders/{order}/items` | كتب الطلب مع بيانات الكتاب |
| `POST /orders/{order}/items` | Body: `book_id`, `quantity`, `borrow_date`, `due_date` → `201` |
| `PUT\|PATCH /orders/{order}/items/{item}` | تعديل الكمية أو التواريخ وإعادة حساب المجموع |
| `DELETE /orders/{order}/items/{item}` | `204`، ويُمنع حذف آخر عنصر (`422`) |

لا تُعدّل عناصر الطلب بعد أن يصبح `active` أو `completed`، ويُعاد حساب `total_amount` تلقائياً بعد كل تغيير.

---

## 5. الإشعارات

| النقطة | الوصف |
|---|---|
| `GET /notifications` 🔒 | Query: `unread`، `type`، `per_page`؛ الرد `{ "data": [...], "meta": { "unread_count": 3, ... } }` |
| `GET /notifications/unread-count` 🔒 | `{ "unread_count": 3 }` |
| `GET /notifications/{id}` 🔒 | إشعار واحد (لصاحبه فقط) |
| `PATCH /notifications/{id}/read` 🔒 | تعليم إشعار كمقروء |
| `PATCH /notifications/read-all` 🔒 | تعليم الكل كمقروء |
| `DELETE /notifications/{id}` 🔒 | `204` (لصاحبه فقط) |

أنواع الإشعارات `type`:

| النوع | المستقبل | `data` |
|---|---|---|
| `order_created` | المدير | `order_id`, `customer_name`, `total_amount` |
| `order_status` | المستعير | `order_id`, `status` |
| `payment_status` | المستعير | `order_id`, `payment_status` |
| `due_soon` | المستعير | `order_id`, `book_title`, `due_date`, `days_remaining` |
| `due_today` | المستعير | `order_id`, `book_title`, `due_date`, `days_remaining: 0` |
| `overdue` | المستعير | `order_id`, `book_title`, `due_date`, `days_remaining`, `days_overdue`, `fine` |

أمر التذكير اليومي: `php artisan library:due-reminders` (مجدول يومياً 08:00).

```json
{
  "id": 8,
  "message": "Order #12 status changed to approved.",
  "type": "order_status",
  "data": { "order_id": 12, "status": "approved" },
  "order_id": 12,
  "order_item_id": null,
  "read_at": null,
  "created_at": "2026-12-08T12:20:00+00:00"
}
```

---

## 6. التقارير

### `GET /reports/summary` 🔒 (مدير فقط)

| Query | الوصف |
|---|---|
| `from` | بداية الفترة (افتراضي: قبل 30 يوماً) |
| `to` | نهاية الفترة (افتراضي: اليوم) |

```json
{
  "data": {
    "range": { "from": "2026-11-09", "to": "2026-12-08" },
    "totals": {
      "orders": 26,
      "borrowed_books": 41,
      "active_loans": 7,
      "overdue_items": 2,
      "revenue": 320.5,
      "unpaid_orders": 5
    },
    "orders_by_status": { "pending": 4, "approved": 3, "active": 7, "completed": 11, "rejected": 1 },
    "books": {
      "titles": 18,
      "copies_available": 63,
      "low_stock": [ { "id": 9, "title": "...", "author": "...", "quantity": 1 } ]
    },
    "top_books": [ { "id": 3, "title": "...", "author": "...", "times_borrowed": 6 } ],
    "series": [ { "date": "2026-11-09", "orders": 1, "revenue": 12.0 } ],
    "generated_at": "2026-12-08T14:00:00+00:00"
  }
}
```

### `GET /reports/me` 🔒

| Query | الوصف |
|---|---|
| `from` | بداية الفترة (اختياري) |
| `to` | نهاية الفترة (اختياري) |

> شاشة الملف الشخصي للمستعير تتيح اختيار 7/30/90 يوماً أو فترة مخصصة، ثم تحدّث عدد الطلبات والكتب المستعارة والمتأخرات والمبلغ المدفوع.

```json
{
  "data": {
    "range": { "from": "2026-11-09", "to": "2026-12-08" },
    "totals": {
      "orders": 3,
      "borrowed_books": 5,
      "active_loans": 2,
      "overdue_items": 0,
      "total_spent": 48.0,
      "favorites": 4
    },
    "series": [ { "date": "2026-12-01", "orders": 1, "revenue": 9.0 } ],
    "generated_at": "..."
  }
}
```

---

## 7. إدارة المستخدمين (مدير فقط) 🔒

| النقطة | الوصف |
|---|---|
| `GET /users` | قائمة المستخدمين. Query: `role`، `search` (الاسم/الهاتف)، `per_page` (1..50) |
| `POST /users` | Body: `full_name`, `phone` (فريد), `password` (8+), `role` (`borrower`/`manager`) → `201` |
| `GET /users/{id}` | بيانات مستخدم واحد |
| `PUT\|PATCH /users/{id}` | تعديل جزئي/كلي؛ كلمة المرور تُجزّأ تلقائياً |
| `DELETE /users/{id}` | `204`، ويُرفض بـ `409` إذا كان للمستخدم طلبات |

كل الاستجابات تستخدم `UserResource` ولا تتضمن `password` إطلاقاً. الحذف ممنوع إذا كانت هناك طلبات مرتبطة بالمستخدم حفاظاً على سلامة البيانات.

---

## 8. أمثلة cURL سريعة

```bash
# login
curl -s -X POST http://127.0.0.1:8000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"phone":"0999999999","password":"123456"}'

# طلبات المدير
curl -s http://127.0.0.1:8000/api/orders?status=pending \
  -H "Authorization: Bearer <TOKEN>" \
  -H "Accept: application/json"

# موافقة على طلب
curl -s -X PATCH http://127.0.0.1:8000/api/orders/1/status \
  -H "Authorization: Bearer <TOKEN>" -H "Content-Type: application/json" \
  -d '{"status":"approved"}'
```

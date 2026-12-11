<?php

namespace Database\Seeders;

use App\Models\Book;
use App\Models\BookType;
use App\Models\Notification;
use App\Models\Order;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $types = collect([
            'رواية', 'تاريخ', 'علوم', 'تقنية', 'أطفال', 'تنمية بشرية', 'فلسفة',
        ])->mapWithKeys(fn ($name) => [
            $name => BookType::firstOrCreate(['name' => $name]),
        ]);

        $manager = User::firstOrCreate(
            ['phone' => '0999999999'],
            [
                'full_name' => 'سامر الحلبي',
                'password' => Hash::make('123456'),
                'role' => User::ROLE_MANAGER,
            ]
        );

        $borrowers = collect([
            ['full_name' => 'ليان أحمد', 'phone' => '0988888888'],
            ['full_name' => 'عمر خالد', 'phone' => '0977777777'],
            ['full_name' => 'نور سمير', 'phone' => '0966666666'],
        ])->map(fn ($row) => User::firstOrCreate(
            ['phone' => $row['phone']],
            [
                'full_name' => $row['full_name'],
                'password' => Hash::make('123456'),
                'role' => User::ROLE_BORROWER,
            ]
        ));

        $books = [
            ['مئة عام من العزلة', 'غابرييل غارسيا ماركيز', 'رواية', 8, 1500, 'ملحمة عائلية تروي حكاية قرية ماكوندو عبر سبعة أجيال.'],
            ['ذاكرة الجسد', 'أحلام مستغانمي', 'رواية', 6, 1200, 'رواية عربية شهيرة تتناول الذاكرة والحب والحرب.'],
            ['الأسود يليق بك', 'أحلام مستغانمي', 'رواية', 5, 1200, 'حكاية امرأة استثنائية ورجل يبحث عن الحرية.'],
            ['ألف ليلة وليلة', 'تراث شعبي', 'رواية', 7, 1400, 'مجموعة الحكايات الشرقية الأشهر في العالم.'],
            ['تاريخ العرب الحديث', 'فيليب حتي', 'تاريخ', 4, 2000, 'مرجع شامل في تاريخ المنطقة العربية الحديث.'],
            ['دمشق: تاريخ مدينة', 'جون بول', 'تاريخ', 3, 1800, 'رحلة عبر تاريخ دمشق العريق وحاراتها.'],
            ['رحلة ابن بطوطة', 'ابن بطوطة', 'تاريخ', 3, 1500, 'يوميات الرحالة الأشهر في العالم الإسلامي.'],
            ['موجز تاريخ الزمن', 'ستيفن هوكينج', 'علوم', 5, 2200, 'مدخل مبسّط إلى الكون والثقوب السوداء والزمن.'],
            ['الكون الأنيق', 'برايان غرين', 'علوم', 3, 2100, 'شرح لنظريات الأوتار وفهم بنية الكون.'],
            ['Clean Code', 'روبرت سي. مارتن', 'تقنية', 4, 2500, 'مبادئ كتابة كود نظيف وقابل للصيانة.'],
            ['مقدمة في الخوارزميات', 'توماس كورمن', 'تقنية', 2, 3000, 'المرجع الجامعي الأول في تصميم وتحليل الخوارزميات.'],
            ['الأمير الصغير', 'أنطوان دو سانت إكزوبيري', 'أطفال', 10, 800, 'حكاية شعرية عن الصداقة والمعنى.'],
            ['حكايات عالمية', 'مجموعة مؤلفين', 'أطفال', 12, 700, 'قصص قصيرة محبوبة للأطفال من كل العالم.'],
            ['العادات الذرية', 'جيمس كلير', 'تنمية بشرية', 6, 1600, 'دليل عملي لبناء عادات صغيرة ذات أثر كبير.'],
            ['قوة الآن', 'إيكهارت تول', 'تنمية بشرية', 4, 1500, 'كتاب عن العيش في اللحظة الحاضرة والتخلص من القلق.'],
            ['فن اللامبالاة', 'مارك مانسون', 'تنمية بشرية', 8, 1300, 'مقاربة مختلفة للتعامل مع توقعات الحياة.'],
            ['هكذا تكلم زرادشت', 'فريدريك نيتشه', 'فلسفة', 3, 1900, 'عمل فلسفي شعري عن الإنسان الأعلى.'],
            ['الجمهورية', 'أفلاطون', 'فلسفة', 2, 1700, 'حوار مؤسس حول العدالة والدولة المثالية.'],
        ];

        foreach ($books as [$title, $author, $type, $quantity, $price, $description]) {
            Book::firstOrCreate(
                ['title' => $title],
                [
                    'author' => $author,
                    'book_type_id' => $types[$type]->id,
                    'quantity' => $quantity,
                    'daily_price' => $price,
                    'description' => $description,
                ]
            );
        }

        if (Order::query()->exists()) {
            return;
        }

        $catalog = Book::query()->get()->keyBy('title');

        $this->createOrder(
            $borrowers[0],
            [['العادات الذرية', 1, 10], ['موجز تاريخ الزمن', 1, 14]],
            Order::STATUS_ACTIVE,
            Order::PAYMENT_PAID,
            daysAgo: 9
        );

        $this->createOrder(
            $borrowers[1],
            [['مئة عام من العزلة', 2, 7]],
            Order::STATUS_APPROVED,
            Order::PAYMENT_UNPAID,
            daysAgo: 2
        );

        $this->createOrder(
            $borrowers[2],
            [['الأمير الصغير', 1, 5], ['حكايات عالمية', 2, 5]],
            Order::STATUS_PENDING,
            Order::PAYMENT_UNPAID,
            daysAgo: 0
        );

        $this->createOrder(
            $borrowers[0],
            [['ذاكرة الجسد', 1, 3]],
            Order::STATUS_COMPLETED,
            Order::PAYMENT_PAID,
            daysAgo: 24
        );

        $borrowers[0]->favorites()->firstOrCreate(['book_id' => $catalog['الأسود يليق بك']->id]);
        $borrowers[0]->favorites()->firstOrCreate(['book_id' => $catalog['فن اللامبالاة']->id]);
        $borrowers[1]->favorites()->firstOrCreate(['book_id' => $catalog['مقدمة في الخوارزميات']->id]);

        Notification::create([
            'user_id' => $manager->id,
            'order_id' => Order::query()->latest('id')->first()?->id,
            'message' => 'New borrowing request received.',
            'type' => 'order_created',
            'data' => ['order_id' => Order::query()->latest('id')->first()?->id],
        ]);
    }

    /**
     * @param  array<int, array{0: string, 1: int, 2: int}>  $items
     */
    private function createOrder(User $user, array $items, string $status, string $paymentStatus, int $daysAgo): Order
    {
        $today = Carbon::today();
        $orderDate = (clone $today)->subDays($daysAgo);
        $total = 0.0;
        $rows = [];

        foreach ($items as [$title, $quantity, $dueInDays]) {
            $book = Book::where('title', $title)->firstOrFail();
            $dueDate = (clone $orderDate)->addDays($dueInDays);
            $days = max(1, (int) $orderDate->diffInDays($dueDate) + 1);
            $itemTotal = round((float) $book->daily_price * $quantity * $days, 2);
            $total += $itemTotal;

            $rows[] = [
                'book_id' => $book->id,
                'quantity' => $quantity,
                'borrow_date' => $orderDate->toDateString(),
                'due_date' => $dueDate->toDateString(),
                'actual_return_date' => $status === Order::STATUS_COMPLETED ? (clone $orderDate)->addDays(2)->toDateString() : null,
                'daily_price' => $book->daily_price,
                'item_total' => $itemTotal,
            ];

            if (in_array($status, [Order::STATUS_APPROVED, Order::STATUS_ACTIVE], true)) {
                $book->decrement('quantity', min($quantity, $book->quantity));
            }
        }

        $order = Order::create([
            'user_id' => $user->id,
            'status' => $status,
            'payment_status' => $paymentStatus,
            'payment_method' => 'cash',
            'order_date' => $orderDate->toDateString(),
            'total_amount' => round($total, 2),
            'delivery_address' => 'دمشق - المزة - شارع الجلاء',
            'delivery_phone' => $user->phone,
        ]);

        $order->orderItems()->createMany($rows);

        Notification::create([
            'user_id' => $user->id,
            'order_id' => $order->id,
            'message' => "Order #{$order->id} is now {$status}.",
            'type' => 'order_status',
            'data' => ['order_id' => $order->id, 'status' => $status],
        ]);

        return $order;
    }
}

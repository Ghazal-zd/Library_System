<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\OrderResource;
use App\Models\Book;
use App\Models\Notification;
use App\Models\Order;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class OrderController extends Controller
{
    /**
     * Statuses a borrower is allowed to set on their own order.
     */
    private const BORROWER_TRANSITIONS = [
        Order::STATUS_APPROVED => [Order::STATUS_ACTIVE],
        Order::STATUS_ACTIVE => [Order::STATUS_COMPLETED],
    ];

    private const MANAGER_TRANSITIONS = [
        Order::STATUS_PENDING => [Order::STATUS_APPROVED, Order::STATUS_REJECTED],
        Order::STATUS_APPROVED => [Order::STATUS_ACTIVE, Order::STATUS_COMPLETED, Order::STATUS_REJECTED],
        Order::STATUS_ACTIVE => [Order::STATUS_COMPLETED],
    ];

    public function listOrders(Request $request): JsonResponse
    {
        $user = $request->user();

        $filters = $request->validate([
            'status' => ['nullable', Rule::in(Order::STATUSES)],
            'payment_status' => ['nullable', Rule::in([Order::PAYMENT_PAID, Order::PAYMENT_UNPAID])],
            'search' => ['nullable', 'string', 'max:100'],
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:50'],
        ]);

        $query = Order::query()
            ->with(['orderItems.book.bookType', 'user'])
            ->withCount('orderItems');

        if (! $user->isManager()) {
            $query->where('user_id', $user->id);
        }

        if (! empty($filters['status'])) {
            $query->where('status', $filters['status']);
        }

        if (! empty($filters['payment_status'])) {
            $query->where('payment_status', $filters['payment_status']);
        }

        if (! empty($filters['from'])) {
            $query->whereDate('order_date', '>=', $filters['from']);
        }

        if (! empty($filters['to'])) {
            $query->whereDate('order_date', '<=', $filters['to']);
        }

        if (! empty($filters['search'])) {
            $search = trim($filters['search']);
            $query->where(function ($q) use ($search) {
                $q->where('id', $search)
                    ->orWhereHas('user', function ($userQuery) use ($search) {
                        $userQuery->where('full_name', 'like', "%{$search}%")
                            ->orWhere('phone', 'like', "%{$search}%");
                    })
                    ->orWhereHas('orderItems.book', fn ($bookQuery) => $bookQuery->where('title', 'like', "%{$search}%"));
            });
        }

        $orders = $query->latest()->paginate($filters['per_page'] ?? 15);

        return response()->json([
            'data' => OrderResource::collection($orders->items()),
            'meta' => [
                'current_page' => $orders->currentPage(),
                'last_page' => $orders->lastPage(),
                'per_page' => $orders->perPage(),
                'total' => $orders->total(),
            ],
        ]);
    }

    public function createOrder(Request $request): JsonResponse
    {
        $data = $request->validate([
            'items' => ['required', 'array', 'min:1', 'max:20'],
            'items.*.book_id' => ['required', 'integer', 'distinct', 'exists:books,id'],
            'items.*.quantity' => ['required', 'integer', 'min:1', 'max:20'],
            'items.*.due_date' => ['required', 'date', 'after_or_equal:today'],
            'delivery_address' => ['required', 'string', 'max:255'],
            'delivery_phone' => ['required', 'string', 'max:20'],
            'payment_method' => ['nullable', Rule::in(['cash', 'card', 'transfer'])],
        ]);

        $user = $request->user();

        $order = DB::transaction(function () use ($data, $user) {
            $bookIds = collect($data['items'])->pluck('book_id')->all();
            $books = Book::query()->whereIn('id', $bookIds)->lockForUpdate()->get()->keyBy('id');

            $today = Carbon::today();
            $total = 0.0;
            $items = [];

            foreach ($data['items'] as $row) {
                $book = $books->get($row['book_id']);

                if (! $book) {
                    throw ValidationException::withMessages([
                        'items' => ["Book #{$row['book_id']} was not found."],
                    ]);
                }

                if ($book->quantity < $row['quantity']) {
                    throw ValidationException::withMessages([
                        'items' => ["Only {$book->quantity} copies of \"{$book->title}\" are available."],
                    ]);
                }

                $dueDate = Carbon::parse($row['due_date'])->startOfDay();
                $days = max(1, (int) $today->diffInDays($dueDate) + 1);
                $itemTotal = round((float) $book->daily_price * $row['quantity'] * $days, 2);

                $total += $itemTotal;

                $items[] = [
                    'book_id' => $book->id,
                    'quantity' => $row['quantity'],
                    'borrow_date' => $today->toDateString(),
                    'due_date' => $dueDate->toDateString(),
                    'daily_price' => $book->daily_price,
                    'item_total' => $itemTotal,
                ];
            }

            $order = Order::create([
                'user_id' => $user->id,
                'status' => Order::STATUS_PENDING,
                'payment_status' => Order::PAYMENT_UNPAID,
                'payment_method' => $data['payment_method'] ?? 'cash',
                'order_date' => $today->toDateString(),
                'total_amount' => round($total, 2),
                'delivery_address' => $data['delivery_address'],
                'delivery_phone' => $data['delivery_phone'],
            ]);

            $order->orderItems()->createMany($items);

            $this->notifyManagersAboutNewOrder($order, $user);

            return $order;
        });

        $order->load(['orderItems.book.bookType', 'user'])->loadCount('orderItems');

        return response()->json(['data' => new OrderResource($order)], 201);
    }

    public function showOrder(Request $request, Order $order): JsonResponse
    {
        $this->ensureCanViewOrder($request, $order);

        $order->load(['orderItems.book.bookType', 'user'])->loadCount('orderItems');

        return response()->json(['data' => new OrderResource($order)]);
    }

    public function changeOrderStatus(Request $request, Order $order): JsonResponse
    {
        $data = $request->validate([
            'status' => ['required', Rule::in(Order::STATUSES)],
        ]);

        $user = $request->user();
        $this->ensureCanViewOrder($request, $order);

        if ($order->status === $data['status']) {
            return response()->json(['data' => new OrderResource($order->load(['orderItems.book.bookType', 'user']))]);
        }

        $transitions = $user->isManager() ? self::MANAGER_TRANSITIONS : self::BORROWER_TRANSITIONS;

        if (! in_array($data['status'], $transitions[$order->status] ?? [], true)) {
            return response()->json([
                'message' => "The order cannot be moved from \"{$order->status}\" to \"{$data['status']}\".",
            ], 422);
        }

        DB::transaction(function () use ($order, $data) {
            $order->load('orderItems');

            if ($data['status'] === Order::STATUS_APPROVED) {
                $this->reserveBookStock($order);
            }

            if ($data['status'] === Order::STATUS_COMPLETED) {
                $this->releaseBookStock($order);
            }

            $order->update(['status' => $data['status']]);
        });

        $this->notifyBorrowerAboutOrder(
            $order,
            'order_status',
            "Order #{$order->id} status changed to {$order->status}.",
            ['order_id' => $order->id, 'status' => $order->status]
        );

        $order->refresh()->load(['orderItems.book.bookType', 'user'])->loadCount('orderItems');

        return response()->json(['data' => new OrderResource($order)]);
    }

    public function updatePaymentStatus(Request $request, Order $order): JsonResponse
    {
        $data = $request->validate([
            'payment_status' => ['required', Rule::in([Order::PAYMENT_PAID, Order::PAYMENT_UNPAID])],
        ]);

        $order->update(['payment_status' => $data['payment_status']]);

        $this->notifyBorrowerAboutOrder(
            $order,
            'payment_status',
            "Payment for order #{$order->id} is now {$order->payment_status}.",
            ['order_id' => $order->id, 'payment_status' => $order->payment_status]
        );

        $order->load(['orderItems.book.bookType', 'user'])->loadCount('orderItems');

        return response()->json(['data' => new OrderResource($order)]);
    }

    private function ensureCanViewOrder(Request $request, Order $order): void
    {
        $user = $request->user();

        abort_unless(
            $user->isManager() || $order->user_id === $user->id,
            403,
            'This order does not belong to you.'
        );
    }

    private function reserveBookStock(Order $order): void
    {
        foreach ($order->orderItems as $item) {
            $book = Book::query()->lockForUpdate()->find($item->book_id);

            if (! $book || $book->quantity < $item->quantity) {
                throw ValidationException::withMessages([
                    'status' => ["Not enough copies of \"{$item->book?->title}\" to approve this order."],
                ]);
            }

            $book->decrement('quantity', $item->quantity);
        }
    }

    private function releaseBookStock(Order $order): void
    {
        foreach ($order->orderItems as $item) {
            Book::whereKey($item->book_id)->increment('quantity', $item->quantity);

            if (! $item->actual_return_date) {
                $item->update(['actual_return_date' => Carbon::today()->toDateString()]);
            }
        }
    }

    private function notifyManagersAboutNewOrder(Order $order, User $borrower): void
    {
        $managers = User::query()->where('role', User::ROLE_MANAGER)->pluck('id');

        foreach ($managers as $managerId) {
            Notification::create([
                'user_id' => $managerId,
                'order_id' => $order->id,
                'message' => "New borrowing request #{$order->id} from {$borrower->full_name}.",
                'type' => 'order_created',
                'data' => [
                    'order_id' => $order->id,
                    'customer_name' => $borrower->full_name,
                    'total_amount' => (float) $order->total_amount,
                    'items_count' => $order->orderItems()->count(),
                ],
            ]);
        }
    }

    private function notifyBorrowerAboutOrder(Order $order, string $type, string $message, array $data): void
    {
        Notification::create([
            'user_id' => $order->user_id,
            'order_id' => $order->id,
            'message' => $message,
            'type' => $type,
            'data' => $data,
        ]);
    }
}

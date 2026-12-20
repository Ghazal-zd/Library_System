<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\OrderResource;
use App\Models\Order;
use App\Services\OrderService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Validation\Rule;

class OrderController extends Controller
{
    public function __construct(private readonly OrderService $orderService)
    {
    }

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

        $today = Carbon::today()->toDateString();

        $items = collect($data['items'])->map(fn (array $item) => [
            'book_id' => $item['book_id'],
            'quantity' => $item['quantity'],
            'borrow_date' => $today,
            'due_date' => $item['due_date'],
        ])->all();

        $order = $this->orderService->createOrder([
            'user_id' => $request->user()->id,
            'items' => $items,
            'delivery_address' => $data['delivery_address'],
            'delivery_phone' => $data['delivery_phone'],
            'payment_method' => $data['payment_method'] ?? 'cash',
        ]);

        return response()->json(['data' => new OrderResource($this->loadOrderDetails($order))], 201);
    }

    public function showOrder(Request $request, Order $order): JsonResponse
    {
        $this->ensureCanViewOrder($request, $order);

        return response()->json(['data' => new OrderResource($this->loadOrderDetails($order))]);
    }

    public function changeOrderStatus(Request $request, Order $order): JsonResponse
    {
        $data = $request->validate([
            'status' => ['required', Rule::in(Order::STATUSES)],
        ]);

        $this->ensureCanViewOrder($request, $order);

        if ($request->user()->isManager() === false
            && ! in_array($data['status'], [Order::STATUS_ACTIVE, Order::STATUS_COMPLETED], true)) {
            return response()->json([
                'message' => 'Borrowers can only confirm receipt or return of an order.',
            ], 422);
        }

        if ($order->status === $data['status']) {
            return response()->json(['data' => new OrderResource($this->loadOrderDetails($order))]);
        }

        $order = $this->orderService->changeStatus($order, $data['status']);

        return response()->json(['data' => new OrderResource($this->loadOrderDetails($order))]);
    }

    public function updatePaymentStatus(Request $request, Order $order): JsonResponse
    {
        $data = $request->validate([
            'payment_status' => ['required', Rule::in([Order::PAYMENT_PAID, Order::PAYMENT_UNPAID])],
        ]);

        $order = $this->orderService->updatePaymentStatus($order, $data['payment_status']);

        return response()->json(['data' => new OrderResource($this->loadOrderDetails($order))]);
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

    private function loadOrderDetails(Order $order): Order
    {
        return $order->refresh()
            ->load(['orderItems.book.bookType', 'user'])
            ->loadCount('orderItems');
    }
}

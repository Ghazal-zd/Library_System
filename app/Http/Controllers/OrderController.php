<?php

namespace App\Http\Controllers;

use App\Http\Requests\ChangeOrderStatusRequest;
use App\Http\Requests\StoreOrderRequest;
use App\Http\Requests\UpdateOrderRequest;
use App\Http\Resources\OrderResource;
use App\Models\Order;
use App\Services\OrderService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class OrderController extends Controller
{
    public function __construct(private readonly OrderService $orderService)
    {
    }

    /**
     * List orders with the filters the frontend needs:
     * status, payment_status, user_id, search (user name or phone),
     * overdue only, and an order_date range (from / to).
     */
    public function ListOfOrders(Request $request): AnonymousResourceCollection
    {
        $orders = Order::query()
            ->with('user')
            ->withCount('items')
            ->when($request->filled('status'), fn ($query) => $query->where('status', $request->input('status')))
            ->when($request->filled('payment_status'), fn ($query) => $query->where('payment_status', $request->input('payment_status')))
            ->when($request->filled('user_id'), fn ($query) => $query->where('user_id', $request->input('user_id')))
            ->when($request->filled('search'), function ($query) use ($request) {
                $search = $request->input('search');
                $query->whereHas('user', fn ($user) => $user
                    ->where('full_name', 'like', "%{$search}%")
                    ->orWhere('phone', 'like', "%{$search}%"));
            })
            ->when($request->boolean('overdue'), function ($query) {
                // Active orders that passed their due date and are not back yet.
                $query->where('status', Order::STATUS_ACTIVE)
                    ->whereHas('items', fn ($item) => $item
                        ->whereNull('actual_return_date')
                        ->where('due_date', '<', now()->toDateString()));
            })
            ->when($request->filled('from'), fn ($query) => $query->whereDate('order_date', '>=', $request->input('from')))
            ->when($request->filled('to'), fn ($query) => $query->whereDate('order_date', '<=', $request->input('to')))
            ->latest()
            ->paginate(15);

        return OrderResource::collection($orders);
    }

    /**
     * Create an order with its books.
     * The totals are calculated from the daily price and the borrow days.
     */
    public function CreateOrder(StoreOrderRequest $request): JsonResponse
    {
        $order = $this->orderService->createOrder($request->validated());

        return (new OrderResource($order))
            ->response()
            ->setStatusCode(201);
    }

    /**
     * Show one order with its user and its books.
     */
    public function ShowOrder(Order $order): OrderResource
    {
        return new OrderResource($order->load(['user', 'items.book']));
    }

    /**
     * Update the order header: the date and the payment status.
     */
    public function UpdateOrder(UpdateOrderRequest $request, Order $order): OrderResource
    {
        $order->update($request->validated());

        return new OrderResource($order->load(['user', 'items.book']));
    }

    /**
     * Move the order along its status flow.
     * Handing out the books lowers the stock, completing returns it.
     */
    public function ChangeOrderStatus(ChangeOrderStatusRequest $request, Order $order): OrderResource
    {
        $order = $this->orderService->changeStatus($order, $request->validated('status'));

        return new OrderResource($order);
    }

    /**
     * Delete an order that never started.
     * Its items go with it because the foreign key cascades.
     */
    public function DeleteOrder(Order $order): JsonResponse
    {
        if (! $order->canBeDeleted()) {
            return response()->json([
                'message' => 'An order that is handed out or completed cannot be deleted.',
            ], 409);
        }

        $order->delete();

        return response()->json(status: 204);
    }
}

<?php

namespace App\Http\Controllers;

use App\Http\Requests\StoreOrderItemRequest;
use App\Http\Requests\UpdateOrderItemRequest;
use App\Http\Resources\OrderItemResource;
use App\Models\Order;
use App\Models\OrderItem;
use App\Services\OrderService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\ValidationException;

class OrderItemController extends Controller
{
    public function __construct(private readonly OrderService $orderService)
    {
    }

    public function listOrderItems(Order $order): AnonymousResourceCollection
    {
        return OrderItemResource::collection($order->items()->with('book')->get());
    }

    public function createOrderItem(StoreOrderItemRequest $request, Order $order): JsonResponse
    {
        $item = $this->orderService->addItem($order, $request->validated());

        return (new OrderItemResource($item))
            ->response()
            ->setStatusCode(201);
    }

    public function updateOrderItem(UpdateOrderItemRequest $request, Order $order, OrderItem $item): OrderItemResource
    {
        $this->ensureItemBelongsToOrder($order, $item);

        return new OrderItemResource($this->orderService->updateItem($item, $request->validated()));
    }

    public function deleteOrderItem(Order $order, OrderItem $item): JsonResponse
    {
        $this->ensureItemBelongsToOrder($order, $item);

        $this->orderService->deleteItem($item);

        return response()->json(status: 204);
    }

    private function ensureItemBelongsToOrder(Order $order, OrderItem $item): void
    {
        if ($item->order_id !== $order->id) {
            throw ValidationException::withMessages([
                'item' => 'This book is not part of the given order.',
            ]);
        }
    }
}

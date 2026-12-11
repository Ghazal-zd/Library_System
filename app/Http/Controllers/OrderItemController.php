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

    /**
     * List the books of one order.
     */
    public function ListOfOrderItems(Order $order): AnonymousResourceCollection
    {
        return OrderItemResource::collection($order->items()->with('book')->get());
    }

    /**
     * Add a book to an order and raise the order total.
     */
    public function AddNewOrderItem(StoreOrderItemRequest $request, Order $order): JsonResponse
    {
        $item = $this->orderService->addItem($order, $request->validated());

        return (new OrderItemResource($item))
            ->response()
            ->setStatusCode(201);
    }

    /**
     * Change the quantity or the dates of one book in an order.
     */
    public function UpdateOrderItem(UpdateOrderItemRequest $request, Order $order, OrderItem $item): OrderItemResource
    {
        $this->ensureItemBelongsToOrder($order, $item);

        return new OrderItemResource($this->orderService->updateItem($item, $request->validated()));
    }

    /**
     * Remove a book from an order and lower the order total.
     */
    public function DeleteOrderItem(Order $order, OrderItem $item): JsonResponse
    {
        $this->ensureItemBelongsToOrder($order, $item);

        $this->orderService->deleteItem($item);

        return response()->json(status: 204);
    }

    /**
     * Return 404 when the item belongs to another order.
     */
    private function ensureItemBelongsToOrder(Order $order, OrderItem $item): void
    {
        if ($item->order_id !== $order->id) {
            throw ValidationException::withMessages([
                'item' => 'This book is not part of the given order.',
            ]);
        }
    }
}

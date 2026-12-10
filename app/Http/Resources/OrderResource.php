<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin \App\Models\Order
 */
class OrderResource extends JsonResource
{
    /**
     * Shape the order data that goes to the client.
     * The relations are added only when they were loaded with the order.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'user' => new UserResource($this->whenLoaded('user')),
            'status' => $this->status,
            'payment_status' => $this->payment_status,
            'order_date' => $this->order_date?->toDateString(),
            'total_amount' => (float) $this->total_amount,
            'items' => OrderItemResource::collection($this->whenLoaded('items', fn () => $this->items, [])),
            'items_count' => $this->whenCounted('items'),
            'fine_total' => $this->whenLoaded('items', fn () => round($this->items->sum(fn ($item) => $item->fine()), 2), 0),
            'created_at' => $this->created_at?->toDateTimeString(),
            'updated_at' => $this->updated_at?->toDateTimeString(),
        ];
    }
}

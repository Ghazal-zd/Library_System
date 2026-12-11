<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class OrderResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'user_id' => $this->user_id,
            'user' => new UserResource($this->whenLoaded('user')),
            'status' => $this->status,
            'payment_status' => $this->payment_status,
            'payment_method' => $this->payment_method,
            'order_date' => $this->order_date?->toDateString(),
            'total_amount' => (float) $this->total_amount,
            'delivery_address' => $this->delivery_address,
            'delivery_phone' => $this->delivery_phone,
            'items' => OrderItemResource::collection($this->whenLoaded('orderItems')),
            'items_count' => $this->whenCounted('orderItems'),
            'fine_total' => $this->whenLoaded(
                'orderItems',
                fn () => round($this->orderItems->sum(fn ($item) => $item->fine()), 2),
                0
            ),
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}

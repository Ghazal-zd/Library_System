<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin \App\Models\OrderItem
 */
class OrderItemResource extends JsonResource
{
    /**
     * Shape the order item data that goes to the client.
     * The late days and the fine are calculated, not stored.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'order_id' => $this->order_id,
            'book' => new BookResource($this->whenLoaded('book')),
            'quantity' => $this->quantity,
            'borrow_date' => $this->borrow_date?->toDateString(),
            'due_date' => $this->due_date?->toDateString(),
            'actual_return_date' => $this->actual_return_date?->toDateString(),
            'borrowed_days' => $this->borrowedDays(),
            'late_days' => $this->lateDays(),
            'fine' => $this->fine(),
            'daily_price' => (float) $this->daily_price,
            'item_total' => (float) $this->item_total,
            'created_at' => $this->created_at?->toDateTimeString(),
            'updated_at' => $this->updated_at?->toDateTimeString(),
        ];
    }
}

<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class OrderItemResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'book_id' => $this->book_id,
            'book' => new BookResource($this->whenLoaded('book')),
            'quantity' => $this->quantity,
            'borrow_date' => $this->borrow_date?->toDateString(),
            'due_date' => $this->due_date?->toDateString(),
            'actual_return_date' => $this->actual_return_date?->toDateString(),
            'daily_price' => (float) $this->daily_price,
            'item_total' => (float) $this->item_total,
            'days_remaining' => $this->due_date
                ? (int) now()->startOfDay()->diffInDays($this->due_date->startOfDay(), false)
                : null,
        ];
    }
}

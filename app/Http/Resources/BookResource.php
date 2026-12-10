<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin \App\Models\Book
 */
class BookResource extends JsonResource
{
    /**
     * Shape the book data that goes to the client.
     * The book type is added only when it was loaded with the book.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'title' => $this->title,
            'author' => $this->author,
            'quantity' => $this->quantity,
            'is_available' => $this->isAvailable(),
            'daily_price' => (float) $this->daily_price,
            'description' => $this->description,
            'book_type' => new BookTypeResource($this->whenLoaded('bookType')),
            'created_at' => $this->created_at?->toDateTimeString(),
            'updated_at' => $this->updated_at?->toDateTimeString(),
        ];
    }
}

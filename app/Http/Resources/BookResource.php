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
            'book_type_id' => $this->book_type_id,
            'book_type' => new BookTypeResource($this->whenLoaded('bookType')),
            'quantity' => $this->quantity,
            'is_available' => $this->isAvailable(),
            'daily_price' => (float) $this->daily_price,
            'description' => $this->description,
            'is_favorite' => (bool) ($this->is_favorite ?? false),
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}

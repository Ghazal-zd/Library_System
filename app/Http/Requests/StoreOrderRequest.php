<?php

namespace App\Http\Requests;

use App\Models\Book;
use App\Models\Order;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

class StoreOrderRequest extends FormRequest
{
    /**
     * Access control (borrower or manager) comes in the auth phase.
     */
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Validation rules for creating an order with its books.
     *
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'user_id' => ['required', 'integer', 'exists:users,id'],
            'order_date' => ['nullable', 'date'],
            'payment_status' => ['nullable', 'in:'.Order::PAYMENT_PAID.','.Order::PAYMENT_UNPAID],
            'items' => ['required', 'array', 'min:1'],
            'items.*.book_id' => ['required', 'integer', 'exists:books,id'],
            'items.*.quantity' => ['required', 'integer', 'min:1'],
            'items.*.borrow_date' => ['required', 'date'],
            'items.*.due_date' => ['required', 'date', 'after_or_equal:items.*.borrow_date'],
        ];
    }

    /**
     * Refuse a repeated book and a quantity larger than the stock.
     *
     * @return array<int, callable>
     */
    public function after(): array
    {
        return [
            function (Validator $validator) {
                $items = $this->input('items');

                if (! is_array($items)) {
                    return;
                }

                $seen = [];

                foreach ($items as $index => $item) {
                    $bookId = $item['book_id'] ?? null;

                    if ($bookId && in_array($bookId, $seen, true)) {
                        $validator->errors()->add("items.{$index}.book_id", 'This book is already in the order.');

                        continue;
                    }

                    $seen[] = $bookId;

                    $book = $bookId ? Book::find($bookId) : null;
                    $quantity = (int) ($item['quantity'] ?? 0);

                    if ($book && $quantity > $book->quantity) {
                        $validator->errors()->add("items.{$index}.quantity", "Only {$book->quantity} copies of \"{$book->title}\" are available.");
                    }
                }
            },
        ];
    }
}

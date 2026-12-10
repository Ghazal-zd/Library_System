<?php

namespace App\Http\Requests;

use App\Models\Book;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

class StoreOrderItemRequest extends FormRequest
{
    /**
     * Access control comes in the auth phase.
     */
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Validation rules for adding a book to an order.
     *
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'book_id' => ['required', 'integer', 'exists:books,id'],
            'quantity' => ['required', 'integer', 'min:1'],
            'borrow_date' => ['required', 'date'],
            'due_date' => ['required', 'date', 'after_or_equal:borrow_date'],
        ];
    }

    /**
     * Refuse a quantity larger than the stock.
     *
     * @return array<int, callable>
     */
    public function after(): array
    {
        return [
            function (Validator $validator) {
                $book = Book::find($this->input('book_id'));

                if ($book && (int) $this->input('quantity') > $book->quantity) {
                    $validator->errors()->add('quantity', "Only {$book->quantity} copies of \"{$book->title}\" are available.");
                }
            },
        ];
    }
}

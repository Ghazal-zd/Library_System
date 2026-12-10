<?php

namespace App\Http\Requests;

use App\Models\Book;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

class UpdateOrderItemRequest extends FormRequest
{
    /**
     * Access control comes in the auth phase.
     */
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Validation rules for changing one order item.
     * Every field is optional so a partial update is allowed.
     *
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'book_id' => ['sometimes', 'required', 'integer', 'exists:books,id'],
            'quantity' => ['sometimes', 'required', 'integer', 'min:1'],
            'borrow_date' => ['sometimes', 'required', 'date'],
            'due_date' => ['sometimes', 'required', 'date'],
        ];
    }

    /**
     * Check the merged values: the dates order and the stock.
     *
     * @return array<int, callable>
     */
    public function after(): array
    {
        return [
            function (Validator $validator) {
                $item = $this->route('item');

                $borrowDate = $this->input('borrow_date', $item->borrow_date->toDateString());
                $dueDate = $this->input('due_date', $item->due_date->toDateString());

                if ($dueDate < $borrowDate) {
                    $validator->errors()->add('due_date', 'The due date must be after or equal to the borrow date.');
                }

                $book = Book::find($this->input('book_id', $item->book_id));
                $quantity = (int) $this->input('quantity', $item->quantity);

                if ($book && $quantity > $book->quantity) {
                    $validator->errors()->add('quantity', "Only {$book->quantity} copies of \"{$book->title}\" are available.");
                }
            },
        ];
    }
}

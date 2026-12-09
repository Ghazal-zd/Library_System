<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StoreBookRequest extends FormRequest
{
    /**
     * Access control (manager only) comes in the auth phase.
     */
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Validation rules for creating a book.
     *
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'title' => ['required', 'string', 'max:255'],
            'book_type_id' => ['required', 'integer', 'exists:book_types,id'],
            'author' => ['required', 'string', 'max:255'],
            'quantity' => ['required', 'integer', 'min:0'],
            'daily_price' => ['required', 'numeric', 'min:0'],
            'description' => ['nullable', 'string'],
        ];
    }
}

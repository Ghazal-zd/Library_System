<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StoreBookTypeRequest extends FormRequest
{
    /**
     * Access control (manager only) comes in the auth phase.
     */
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Validation rules for creating a book type.
     *
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'max:255', 'unique:book_types,name'],
        ];
    }
}

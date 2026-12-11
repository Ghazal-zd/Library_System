<?php

namespace App\Http\Requests;

use App\Models\BookType;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateBookTypeRequest extends FormRequest
{
    /**
     * Access control (manager only) comes in the auth phase.
     */
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Validation rules for updating a book type.
     *
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        /** @var BookType $bookType */
        $bookType = $this->route('book_type');

        return [
            'name' => [
                'sometimes',
                'required',
                'string',
                'max:255',
                Rule::unique('book_types', 'name')->ignore($bookType->id),
            ],
        ];
    }
}

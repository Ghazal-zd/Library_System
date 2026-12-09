<?php

namespace App\Http\Requests;

use App\Models\User;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreUserRequest extends FormRequest
{
    /**
     * User creation is handled by the controller rules only,
     * access control (manager only) comes in the auth phase.
     */
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Validation rules for creating a user.
     *
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'full_name' => ['required', 'string', 'max:255'],
            'phone' => ['required', 'string', 'max:20', 'unique:users,phone'],
            'password' => ['required', 'string', 'min:8'],
            'role' => ['required', Rule::in([User::ROLE_BORROWER, User::ROLE_MANAGER])],
        ];
    }
}

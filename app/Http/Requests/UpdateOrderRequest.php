<?php

namespace App\Http\Requests;

use App\Models\Order;
use Illuminate\Foundation\Http\FormRequest;

class UpdateOrderRequest extends FormRequest
{
    /**
     * Access control (manager only) comes in the auth phase.
     */
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Validation rules for the order header.
     * The books of the order are changed through the order items endpoints.
     *
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'order_date' => ['sometimes', 'required', 'date'],
            'payment_status' => ['sometimes', 'required', 'in:'.Order::PAYMENT_PAID.','.Order::PAYMENT_UNPAID],
        ];
    }
}

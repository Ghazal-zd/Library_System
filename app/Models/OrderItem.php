<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class OrderItem extends Model
{
    protected $fillable = [
        'order_id',
        'book_id',
        'quantity',
        'borrow_date',
        'due_date',
        'actual_return_date',
        'daily_price',
        'item_total',
    ];

    protected function casts(): array
    {
        return [
            'quantity' => 'integer',
            'borrow_date' => 'date:Y-m-d',
            'due_date' => 'date:Y-m-d',
            'actual_return_date' => 'date:Y-m-d',
            'daily_price' => 'decimal:2',
            'item_total' => 'decimal:2',
        ];
    }

    public function order(): BelongsTo
    {
        return $this->belongsTo(Order::class);
    }

    public function book(): BelongsTo
    {
        return $this->belongsTo(Book::class);
    }

    public function notifications(): HasMany
    {
        return $this->hasMany(Notification::class);
    }
}

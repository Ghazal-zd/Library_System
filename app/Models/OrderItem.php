<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class OrderItem extends Model
{
    /**
     * The attributes that are mass assignable.
     *
     * @var list<string>
     */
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

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'quantity' => 'integer',
            'borrow_date' => 'date',
            'due_date' => 'date',
            'actual_return_date' => 'date',
            'daily_price' => 'decimal:2',
            'item_total' => 'decimal:2',
        ];
    }

    /**
     * Number of days the book is borrowed.
     * A same-day borrow counts as one day.
     */
    public function borrowedDays(): int
    {
        $days = (int) $this->borrow_date->startOfDay()->diffInDays($this->due_date->startOfDay());

        return max(1, $days);
    }

    /**
     * Late days compared to the due date.
     * Uses the return date when the book is back, the current day otherwise.
     */
    public function lateDays(): int
    {
        $end = ($this->actual_return_date ?? now())->startOfDay();
        $late = (int) $this->due_date->startOfDay()->diffInDays($end);

        return max(0, $late);
    }

    /**
     * Fine for the late days: late days * daily price * quantity.
     */
    public function fine(): float
    {
        return round($this->lateDays() * (float) $this->daily_price * $this->quantity, 2);
    }

    /**
     * Total price of this item: quantity * daily price * borrowed days.
     */
    public static function calculateTotal(int $quantity, float $dailyPrice, int $days): float
    {
        return round($quantity * $dailyPrice * max(1, $days), 2);
    }

    public function order()
    {
        return $this->belongsTo(Order::class);
    }

    public function book()
    {
        return $this->belongsTo(Book::class);
    }

    public function notifications()
    {
        return $this->hasMany(Notification::class);
    }
}

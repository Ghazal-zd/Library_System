<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Book extends Model
{
    /**
     * The attributes that are mass assignable.
     *
     * @var list<string>
     */
    protected $fillable = [
        'title',
        'book_type_id',
        'author',
        'quantity',
        'daily_price',
        'description',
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
            'daily_price' => 'decimal:2',
        ];
    }

    /**
     * Check if at least one copy is available for borrowing.
     */
    public function isAvailable(): bool
    {
        return $this->quantity > 0;
    }

    public function bookType()
    {
        return $this->belongsTo(BookType::class);
    }

    public function orderItems()
    {
        return $this->hasMany(OrderItem::class);
    }

    public function favorites()
    {
        return $this->hasMany(Favorite::class);
    }
}

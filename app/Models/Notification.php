<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Notification extends Model
{
    public const TYPE_ORDER_CREATED = 'order_created';

    public const TYPE_ORDER_STATUS = 'order_status';

    public const TYPE_ORDER_APPROVED = 'order_approved';

    public const TYPE_ORDER_REJECTED = 'order_rejected';

    public const TYPE_ORDER_ACTIVE = 'order_active';

    public const TYPE_ORDER_COMPLETED = 'order_completed';

    public const TYPE_PAYMENT_STATUS = 'payment_status';

    public const TYPE_DUE_SOON = 'due_soon';

    public const TYPE_DUE_TODAY = 'due_today';

    public const TYPE_OVERDUE = 'overdue';

    protected $fillable = [
        'user_id',
        'order_id',
        'order_item_id',
        'message',
        'type',
        'data',
        'read_at',
    ];

    protected function casts(): array
    {
        return [
            'read_at' => 'datetime',
            'data' => 'array',
        ];
    }

    public function isRead(): bool
    {
        return $this->read_at !== null;
    }

    public function markAsRead(): void
    {
        if (! $this->isRead()) {
            $this->update(['read_at' => now()]);
        }
    }

    public function scopeUnread(Builder $query): Builder
    {
        return $query->whereNull('read_at');
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function order(): BelongsTo
    {
        return $this->belongsTo(Order::class);
    }

    public function orderItem(): BelongsTo
    {
        return $this->belongsTo(OrderItem::class);
    }
}

<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Notification extends Model
{
    /**
     * Notification type for a new borrowing request sent to the managers.
     */
    public const TYPE_ORDER_CREATED = 'order_created';

    /**
     * Notification type for an order status change.
     */
    public const TYPE_ORDER_STATUS = 'order_status';

    /**
     * Notification type for an approved order.
     */
    public const TYPE_ORDER_APPROVED = 'order_approved';

    /**
     * Notification type for a rejected order.
     */
    public const TYPE_ORDER_REJECTED = 'order_rejected';

    /**
     * Notification type for a handed out order (with the return date).
     */
    public const TYPE_ORDER_ACTIVE = 'order_active';

    /**
     * Notification type for a completed order (with the fine).
     */
    public const TYPE_ORDER_COMPLETED = 'order_completed';

    /**
     * Notification type for a payment status change.
     */
    public const TYPE_PAYMENT_STATUS = 'payment_status';

    /**
     * Notification type for a return date that is near.
     */
    public const TYPE_DUE_SOON = 'due_soon';

    /**
     * Notification type for a return date that is today.
     */
    public const TYPE_DUE_TODAY = 'due_today';

    /**
     * Notification type for a return date that passed.
     */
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

    /**
     * A notification is read when it has a read date.
     */
    public function isRead(): bool
    {
        return $this->read_at !== null;
    }

    /**
     * Save the read date one time only.
     */
    public function markAsRead(): void
    {
        if (! $this->isRead()) {
            $this->update(['read_at' => now()]);
        }
    }

    /**
     * Notifications that the user did not open yet.
     */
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

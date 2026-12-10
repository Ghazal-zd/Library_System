<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;

/**
 * One row is one in-app notification for one user.
 * The client reads these rows, so no mail or push is needed.
 */
class Notification extends Model
{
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

    /**
     * The attributes that are mass assignable.
     *
     * @var list<string>
     */
    protected $fillable = [
        'user_id',
        'order_id',
        'order_item_id',
        'type',
        'message',
        'read_at',
    ];

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'read_at' => 'datetime',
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

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function order()
    {
        return $this->belongsTo(Order::class);
    }

    public function orderItem()
    {
        return $this->belongsTo(OrderItem::class);
    }
}

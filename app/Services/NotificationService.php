<?php

namespace App\Services;

use App\Models\Notification;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\User;
use Illuminate\Support\Carbon;

/**
 * Builds the in-app notifications for the borrower.
 * Status changes send one notification for the order.
 * Due date reminders send one notification for each book.
 */
class NotificationService
{
    /**
     * Every manager gets a notification when a borrower creates an order.
     */
    public function notifyManagersAboutNewOrder(Order $order): void
    {
        $borrower = $order->user;
        $managers = User::query()->where('role', User::ROLE_MANAGER)->pluck('id');

        foreach ($managers as $managerId) {
            $this->createNotification(
                userId: $managerId,
                orderId: $order->id,
                orderItemId: null,
                type: Notification::TYPE_ORDER_CREATED,
                message: "New borrowing request #{$order->id} from {$borrower->full_name}.",
                data: [
                    'order_id' => $order->id,
                    'customer_name' => $borrower->full_name,
                    'total_amount' => (float) $order->total_amount,
                    'items_count' => $order->items()->count(),
                ],
            );
        }
    }

    /**
     * The manager changed the payment status of the order.
     */
    public function notifyPaymentStatus(Order $order): void
    {
        $this->createNotification(
            userId: $order->user_id,
            orderId: $order->id,
            orderItemId: null,
            type: Notification::TYPE_PAYMENT_STATUS,
            message: "Payment for order #{$order->id} is now {$order->payment_status}.",
            data: ['order_id' => $order->id, 'payment_status' => $order->payment_status],
        );
    }

    /**
     * The order was approved, so the books wait at the library.
     */
    public function notifyOrderApproved(Order $order): void
    {
        $this->createNotification(
            userId: $order->user_id,
            orderId: $order->id,
            orderItemId: null,
            type: Notification::TYPE_ORDER_APPROVED,
            message: "Order #{$order->id} was approved. You can pick up the books at the library.",
        );
    }

    /**
     * The order was rejected, so nothing will be handed out.
     */
    public function notifyOrderRejected(Order $order): void
    {
        $this->createNotification(
            userId: $order->user_id,
            orderId: $order->id,
            orderItemId: null,
            type: Notification::TYPE_ORDER_REJECTED,
            message: "Order #{$order->id} was rejected.",
        );
    }

    /**
     * The books were handed out, so the borrower must know the return date.
     */
    public function notifyOrderActive(Order $order): void
    {
        // The first return date is the one the borrower must respect first.
        $firstDueDate = $order->items->min('due_date');
        $dueDate = $firstDueDate ? Carbon::parse($firstDueDate)->toDateString() : 'the due date';

        $this->createNotification(
            userId: $order->user_id,
            orderId: $order->id,
            orderItemId: null,
            type: Notification::TYPE_ORDER_ACTIVE,
            message: "Order #{$order->id} is active. Return the books by {$dueDate}.",
        );
    }

    /**
     * The books came back, with the fine when the return was late.
     */
    public function notifyOrderCompleted(Order $order): void
    {
        $fine = $this->formatMoney($order->items->sum(fn (OrderItem $item) => $item->fine()));

        $this->createNotification(
            userId: $order->user_id,
            orderId: $order->id,
            orderItemId: null,
            type: Notification::TYPE_ORDER_COMPLETED,
            message: "Order #{$order->id} is completed. Fine: {$fine}",
        );
    }

    /**
     * Create the reminders for the books that are near, at or past
     * their return date. The same reminder is never created twice.
     *
     * @return int number of new notifications
     */
    public function sendDueDateReminders(?int $days = null): int
    {
        $today = now()->startOfDay();
        $soonDate = $today->copy()->addDays($days ?? (int) config('notifications.due_soon_days', 2));
        $created = 0;

        // Only books still out of a handed out order need a reminder.
        OrderItem::query()
            ->whereNull('actual_return_date')
            ->whereHas('order', fn ($query) => $query->where('status', Order::STATUS_ACTIVE))
            ->with(['order', 'book'])
            ->each(function (OrderItem $item) use ($today, $soonDate, &$created) {
                $dueDate = $item->due_date->copy()->startOfDay();

                // One reminder per book per day state.
                $type = match (true) {
                    $dueDate->lt($today) => Notification::TYPE_OVERDUE,
                    $dueDate->equalTo($today) => Notification::TYPE_DUE_TODAY,
                    $dueDate->equalTo($soonDate) => Notification::TYPE_DUE_SOON,
                    default => null,
                };

                if ($type !== null && $this->createItemReminder($item, $type)) {
                    $created++;
                }
            });

        return $created;
    }

    private function createItemReminder(OrderItem $item, string $type): bool
    {
        if ($this->reminderAlreadySent($item, $type)) {
            return false;
        }

        $orderId = $item->order_id;
        $title = $item->book?->title ?? 'The book';
        $dueDate = $item->due_date->toDateString();
        $daysRemaining = (int) now()->startOfDay()->diffInDays($item->due_date->copy()->startOfDay(), false);

        $message = match ($type) {
            Notification::TYPE_DUE_SOON => $this->daysLeftMessage($orderId, $title, $dueDate),
            Notification::TYPE_DUE_TODAY => "Order #{$orderId}: \"{$title}\" must be returned today ({$dueDate}).",
            default => "Order #{$orderId}: \"{$title}\" is late. Fine now: {$this->formatMoney($item->fine())}",
        };

        $data = [
            'order_id' => $orderId,
            'book_title' => $title,
            'due_date' => $dueDate,
            'days_remaining' => $daysRemaining,
        ];

        if ($type === Notification::TYPE_OVERDUE) {
            $data['days_overdue'] = max(0, -$daysRemaining);
            $data['fine'] = $item->fine();
        }

        $this->createNotification(
            userId: $item->order->user_id,
            orderId: $orderId,
            orderItemId: $item->id,
            type: $type,
            message: $message,
            data: $data,
        );

        return true;
    }

    /**
     * "in 2 days" vs "in 1 day".
     */
    private function daysLeftMessage(int $orderId, string $title, string $dueDate): string
    {
        $days = (int) now()->startOfDay()->diffInDays($dueDate);
        $left = $days === 1 ? '1 day' : "{$days} days";

        return "Order #{$orderId}: \"{$title}\" must be returned in {$left} ({$dueDate}).";
    }

    private function reminderAlreadySent(OrderItem $item, string $type): bool
    {
        return Notification::query()
            ->where('order_item_id', $item->id)
            ->where('type', $type)
            ->exists();
    }

    private function createNotification(int $userId, ?int $orderId, ?int $orderItemId, string $type, string $message, array $data = []): void
    {
        Notification::create([
            'user_id' => $userId,
            'order_id' => $orderId,
            'order_item_id' => $orderItemId,
            'type' => $type,
            'message' => $message,
            'data' => $data ?: null,
        ]);
    }

    /**
     * Money always shows two decimals in the messages.
     */
    private function formatMoney(float $amount): string
    {
        return number_format(round($amount, 2), 2, '.', '');
    }
}

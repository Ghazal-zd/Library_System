<?php

namespace App\Services;

use App\Models\Book;
use App\Models\Order;
use App\Models\OrderItem;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Holds the borrow business rules so the controllers stay thin.
 * Stock changes and money calculations always run inside a transaction.
 */
class OrderService
{
    public function __construct(private readonly NotificationService $notificationService)
    {
    }

    /**
     * @param  array<string, mixed>  $data
     */
    public function createOrder(array $data): Order
    {
        $order = DB::transaction(function () use ($data) {
            $order = Order::create([
                'user_id' => $data['user_id'],
                'status' => Order::STATUS_PENDING,
                'payment_status' => Order::PAYMENT_UNPAID,
                'payment_method' => $data['payment_method'] ?? 'cash',
                'order_date' => $data['order_date'] ?? now()->toDateString(),
                'total_amount' => 0,
                'delivery_address' => $data['delivery_address'] ?? null,
                'delivery_phone' => $data['delivery_phone'] ?? null,
            ]);

            foreach ($data['items'] as $item) {
                // A new order counts the return day too, so its price stays as before.
                $this->createItem($order, $item, includeReturnDay: true);
            }

            $this->recalculateTotal($order);

            return $order;
        });

        $order->load(['user', 'items.book']);

        // Notify only after the transaction, so a rollback sends nothing.
        $this->notificationService->notifyManagersAboutNewOrder($order);

        return $order;
    }

    /**
     * @param  array<string, mixed>  $data
     */
    public function addItem(Order $order, array $data): OrderItem
    {
        $this->ensureEditable($order);

        $item = DB::transaction(function () use ($order, $data) {
            $item = $this->createItem($order, $data);
            $this->recalculateTotal($order);

            return $item;
        });

        return $item->load('book');
    }

    /**
     * @param  array<string, mixed>  $data
     */
    public function updateItem(OrderItem $item, array $data): OrderItem
    {
        $this->ensureEditable($item->order);

        DB::transaction(function () use ($item, $data) {
            $bookId = $data['book_id'] ?? $item->book_id;
            $book = Book::findOrFail($bookId);
            $quantity = (int) ($data['quantity'] ?? $item->quantity);

            $this->ensureStock($book, $quantity);

            $borrowDate = $data['borrow_date'] ?? $item->borrow_date->toDateString();
            $dueDate = $data['due_date'] ?? $item->due_date->toDateString();
            $days = (int) abs(Carbon::parse($borrowDate)->diffInDays(Carbon::parse($dueDate)));

            $item->update([
                'book_id' => $book->id,
                'quantity' => $quantity,
                'borrow_date' => $borrowDate,
                'due_date' => $dueDate,
                'daily_price' => $book->daily_price,
                'item_total' => OrderItem::calculateTotal($quantity, (float) $book->daily_price, $days),
            ]);

            $this->recalculateTotal($item->order);
        });

        return $item->fresh('book');
    }

    /**
     * The last item is kept, because an order without books makes no sense.
     */
    public function deleteItem(OrderItem $item): void
    {
        $order = $item->order;
        $this->ensureEditable($order);

        if ($order->items()->count() <= 1) {
            throw ValidationException::withMessages([
                'order' => 'An order needs at least one book. Delete the order instead.',
            ]);
        }

        DB::transaction(function () use ($item, $order) {
            $item->delete();
            $this->recalculateTotal($order);
        });
    }

    public function changeStatus(Order $order, string $status): Order
    {
        if (! $order->canChangeStatusTo($status)) {
            throw ValidationException::withMessages([
                'status' => "The status cannot change from {$order->status} to {$status}.",
            ]);
        }

        DB::transaction(function () use ($order, $status) {
            // Books leave the shelf when the order is active (handed out).
            if ($status === Order::STATUS_ACTIVE) {
                $this->handOutBooks($order);
            }

            // Books come back and the return date is saved on completion.
            if ($status === Order::STATUS_COMPLETED) {
                $this->takeBackBooks($order);
            }

            $order->update(['status' => $status]);
        });

        $order = $order->fresh(['user', 'items.book']);

        // Notify only after the transaction, so a rollback sends nothing.
        $this->notifyStatusChange($order, $status);

        return $order;
    }

    public function updatePaymentStatus(Order $order, string $paymentStatus): Order
    {
        $order->update(['payment_status' => $paymentStatus]);

        $order->load(['user', 'items.book']);

        $this->notificationService->notifyPaymentStatus($order);

        return $order;
    }

    private function notifyStatusChange(Order $order, string $status): void
    {
        switch ($status) {
            case Order::STATUS_APPROVED:
                $this->notificationService->notifyOrderApproved($order);
                break;
            case Order::STATUS_REJECTED:
                $this->notificationService->notifyOrderRejected($order);
                break;
            case Order::STATUS_ACTIVE:
                $this->notificationService->notifyOrderActive($order);
                break;
            case Order::STATUS_COMPLETED:
                $this->notificationService->notifyOrderCompleted($order);
                break;
        }
    }

    /**
     * Build one item with the book price taken at this moment.
     *
     * @param  array<string, mixed>  $data
     */
    private function createItem(Order $order, array $data, bool $includeReturnDay = false): OrderItem
    {
        $book = Book::findOrFail($data['book_id']);
        $quantity = (int) $data['quantity'];

        $this->ensureStock($book, $quantity);

        $borrowDate = Carbon::parse($data['borrow_date']);
        $dueDate = Carbon::parse($data['due_date']);
        $days = (int) abs($borrowDate->diffInDays($dueDate));

        if ($includeReturnDay) {
            $days += 1;
        }

        return $order->items()->create([
            'book_id' => $book->id,
            'quantity' => $quantity,
            'borrow_date' => $borrowDate->toDateString(),
            'due_date' => $dueDate->toDateString(),
            'daily_price' => $book->daily_price,
            'item_total' => OrderItem::calculateTotal($quantity, (float) $book->daily_price, $days),
        ]);
    }

    private function recalculateTotal(Order $order): void
    {
        $order->update([
            'total_amount' => $order->items()->sum('item_total'),
        ]);
    }

    /**
     * Decrease the book quantity for each item, with a row lock.
     */
    private function handOutBooks(Order $order): void
    {
        foreach ($order->items as $item) {
            $book = Book::query()->lockForUpdate()->findOrFail($item->book_id);

            if ($book->quantity < $item->quantity) {
                throw ValidationException::withMessages([
                    'stock' => "Not enough copies of \"{$book->title}\" to hand out this order.",
                ]);
            }

            $book->decrement('quantity', $item->quantity);
        }
    }

    /**
     * Put the books back and save the real return date.
     */
    private function takeBackBooks(Order $order): void
    {
        $returnDate = now()->toDateString();

        foreach ($order->items as $item) {
            Book::whereKey($item->book_id)->increment('quantity', $item->quantity);
            $item->update(['actual_return_date' => $item->actual_return_date ?? $returnDate]);
        }
    }

    /**
     * Refuse stock changes when the books are already out of the library.
     */
    private function ensureEditable(Order $order): void
    {
        if (! $order->isEditable()) {
            throw ValidationException::withMessages([
                'order' => 'The books of this order are already handled, so its items cannot change.',
            ]);
        }
    }

    /**
     * Refuse an amount larger than the copies on the shelf.
     */
    private function ensureStock(Book $book, int $quantity): void
    {

        if ($quantity > $book->quantity) {
            throw ValidationException::withMessages([
                'quantity' => "Only {$book->quantity} copies of \"{$book->title}\" are available.",
            ]);
        }
    }
}

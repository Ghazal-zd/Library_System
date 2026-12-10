<?php

namespace Tests\Feature;

use App\Models\Book;
use App\Models\BookType;
use App\Models\Notification;
use App\Models\Order;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class NotificationServiceTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private Book $book;

    protected function setUp(): void
    {
        parent::setUp();

        $this->user = User::factory()->create();

        $bookType = BookType::create(['name' => 'Novel']);
        $this->book = Book::create([
            'title' => 'Clean Code',
            'book_type_id' => $bookType->id,
            'author' => 'Robert Martin',
            'quantity' => 5,
            'daily_price' => 2.5,
        ]);
    }

    /**
     * Build an order with one book and the given status.
     */
    private function makeOrder(string $status = Order::STATUS_PENDING, mixed $dueDate = null): Order
    {
        $order = Order::create([
            'user_id' => $this->user->id,
            'status' => $status,
            'payment_status' => Order::PAYMENT_UNPAID,
            'order_date' => now()->toDateString(),
            'total_amount' => 0,
        ]);

        $order->items()->create([
            'book_id' => $this->book->id,
            'quantity' => 1,
            'borrow_date' => now()->subDays(3)->toDateString(),
            'due_date' => ($dueDate ?? now()->addDays(4))->toDateString(),
            'daily_price' => 2.5,
            'item_total' => 17.5,
        ]);

        return $order->fresh('items');
    }

    /**
     * Approving an order tells the borrower to pick up the books.
     */
    public function test_it_notifies_the_borrower_when_the_order_is_approved(): void
    {
        $order = $this->makeOrder();

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_APPROVED])->assertOk();

        $notification = Notification::first();

        $this->assertSame(Notification::TYPE_ORDER_APPROVED, $notification->type);
        $this->assertSame($this->user->id, $notification->user_id);
        $this->assertSame($order->id, $notification->order_id);
        $this->assertNull($notification->order_item_id);
        $this->assertNull($notification->read_at);
    }

    /**
     * Rejecting an order sends one message too.
     */
    public function test_it_notifies_the_borrower_when_the_order_is_rejected(): void
    {
        $order = $this->makeOrder();

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_REJECTED])->assertOk();

        $this->assertDatabaseHas('notifications', [
            'user_id' => $this->user->id,
            'order_id' => $order->id,
            'type' => Notification::TYPE_ORDER_REJECTED,
        ]);
    }

    /**
     * Handing out the books sends the return date.
     */
    public function test_it_sends_the_return_date_when_the_order_is_active(): void
    {
        $order = $this->makeOrder(Order::STATUS_APPROVED, now()->addDays(5));

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_ACTIVE])->assertOk();

        $notification = Notification::firstOrFail();

        $this->assertSame(Notification::TYPE_ORDER_ACTIVE, $notification->type);
        $this->assertStringContainsString(now()->addDays(5)->toDateString(), $notification->message);
    }

    /**
     * A late return sends the fine in the completed message.
     */
    public function test_it_sends_the_fine_when_the_order_is_completed(): void
    {
        // Two days late, one copy, 2.50 per day = 5.00
        $order = $this->makeOrder(Order::STATUS_ACTIVE, now()->subDays(2));

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_COMPLETED])->assertOk();

        $notification = Notification::firstOrFail();

        $this->assertSame(Notification::TYPE_ORDER_COMPLETED, $notification->type);
        $this->assertStringContainsString('5.00', $notification->message);
    }

    /**
     * Two days before the due date the borrower gets one reminder.
     */
    public function test_it_reminds_the_borrower_before_the_due_date(): void
    {
        $this->travelTo(now()->startOfDay()->setTime(8, 0));

        $order = $this->makeOrder(Order::STATUS_ACTIVE, now()->addDays(2));

        $this->artisan('notifications:due')->assertSuccessful();

        $this->assertDatabaseHas('notifications', [
            'type' => Notification::TYPE_DUE_SOON,
            'order_item_id' => $order->items->first()->id,
        ]);
    }

    /**
     * On the due date the reminder says "today".
     */
    public function test_it_reminds_the_borrower_on_the_due_date(): void
    {
        $this->travelTo(now()->startOfDay()->setTime(8, 0));

        $order = $this->makeOrder(Order::STATUS_ACTIVE, now());

        $this->artisan('notifications:due')->assertSuccessful();

        $notification = Notification::where('type', Notification::TYPE_DUE_TODAY)->firstOrFail();

        $this->assertSame($order->items->first()->id, $notification->order_item_id);
        $this->assertStringContainsString('today', $notification->message);
    }

    /**
     * After the due date the reminder shows the late fine.
     */
    public function test_it_reminds_the_borrower_after_the_due_date(): void
    {
        $this->travelTo(now()->startOfDay()->setTime(8, 0));

        $this->makeOrder(Order::STATUS_ACTIVE, now()->subDays(2));

        $this->artisan('notifications:due')->assertSuccessful();

        $notification = Notification::where('type', Notification::TYPE_OVERDUE)->firstOrFail();

        $this->assertStringContainsString('5.00', $notification->message);
    }

    /**
     * The daily command never creates the same reminder twice.
     */
    public function test_it_does_not_repeat_a_reminder(): void
    {
        $this->travelTo(now()->startOfDay()->setTime(8, 0));

        $this->makeOrder(Order::STATUS_ACTIVE, now()->addDays(2));

        $this->artisan('notifications:due')->assertSuccessful();
        $this->artisan('notifications:due')->assertSuccessful();

        $this->assertDatabaseCount('notifications', 1);
    }

    /**
     * A returned book and an order that never started get no reminder.
     */
    public function test_it_skips_returned_books_and_orders_that_are_not_active(): void
    {
        $returned = $this->makeOrder(Order::STATUS_ACTIVE, now()->addDays(2));
        $returned->items->first()->update(['actual_return_date' => now()->toDateString()]);

        $this->makeOrder(Order::STATUS_APPROVED, now()->addDays(2));

        $this->artisan('notifications:due')->assertSuccessful();

        $this->assertDatabaseCount('notifications', 0);
    }
}

<?php

namespace Tests\Feature;

use App\Models\Book;
use App\Models\BookType;
use App\Models\Notification;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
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
    private function makeOrder(string $status = Order::STATUS_ACTIVE, mixed $dueDate = null): Order
    {
        $order = Order::create([
            'user_id' => $this->user->id,
            'status' => $status,
            'payment_status' => Order::PAYMENT_UNPAID,
            'order_date' => now()->toDateString(),
            'total_amount' => 17.5,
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
     * Two days before the due date the borrower gets one reminder.
     */
    public function test_it_reminds_the_borrower_before_the_due_date(): void
    {
        $this->travelTo(Carbon::parse('2026-01-10 08:00'));
        $order = $this->makeOrder(Order::STATUS_ACTIVE, now()->addDays(2));

        $this->artisan('library:due-reminders')->assertSuccessful();

        $notification = Notification::where('type', Notification::TYPE_DUE_SOON)->firstOrFail();

        $this->assertSame($this->user->id, $notification->user_id);
        $this->assertSame($order->items->first()->id, $notification->order_item_id);
        $this->assertSame('Clean Code', $notification->data['book_title']);
        $this->assertSame(2, $notification->data['days_remaining']);
    }

    /**
     * On the due date the reminder says "today".
     */
    public function test_it_reminds_the_borrower_on_the_due_date(): void
    {
        $this->travelTo(Carbon::parse('2026-01-10 08:00'));
        $order = $this->makeOrder(Order::STATUS_ACTIVE, now());

        $this->artisan('library:due-reminders')->assertSuccessful();

        $notification = Notification::where('type', Notification::TYPE_DUE_TODAY)->firstOrFail();

        $this->assertSame($order->items->first()->id, $notification->order_item_id);
        $this->assertSame(0, $notification->data['days_remaining']);
        $this->assertStringContainsString('today', $notification->message);
    }

    /**
     * After the due date the reminder shows the late fine.
     */
    public function test_it_reminds_the_borrower_after_the_due_date(): void
    {
        $this->travelTo(Carbon::parse('2026-01-10 08:00'));
        $this->makeOrder(Order::STATUS_ACTIVE, now()->subDays(2));

        $this->artisan('library:due-reminders')->assertSuccessful();

        $notification = Notification::where('type', Notification::TYPE_OVERDUE)->firstOrFail();

        $this->assertSame(2, $notification->data['days_overdue']);
        $this->assertEquals(5.0, $notification->data['fine']);
        $this->assertStringContainsString('5.00', $notification->message);
    }

    /**
     * The daily command never creates the same reminder twice.
     */
    public function test_it_does_not_repeat_a_reminder(): void
    {
        $this->travelTo(Carbon::parse('2026-01-10 08:00'));
        $this->makeOrder(Order::STATUS_ACTIVE, now()->addDays(2));

        $this->artisan('library:due-reminders')->assertSuccessful();
        $this->artisan('library:due-reminders')->assertSuccessful();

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

        $this->artisan('library:due-reminders')->assertSuccessful();

        $this->assertDatabaseCount('notifications', 0);
    }

    /**
     * The --days option widens the "soon" window.
     */
    public function test_the_days_option_changes_the_reminder_window(): void
    {
        $this->travelTo(Carbon::parse('2026-01-10 08:00'));
        $order = $this->makeOrder(Order::STATUS_ACTIVE, now()->addDays(3));

        $this->artisan('library:due-reminders', ['--days' => 3])->assertSuccessful();

        $this->assertDatabaseHas('notifications', [
            'type' => Notification::TYPE_DUE_SOON,
            'order_item_id' => $order->items->first()->id,
        ]);
    }

    /**
     * Every reminder knows its order and its book item.
     */
    public function test_notifications_are_linked_to_the_item_and_the_order(): void
    {
        $this->travelTo(Carbon::parse('2026-01-10 08:00'));
        $order = $this->makeOrder(Order::STATUS_ACTIVE, now()->addDay());

        $this->artisan('library:due-reminders', ['--days' => 1])->assertSuccessful();

        $item = OrderItem::firstOrFail();
        $notification = Notification::firstOrFail();

        $this->assertSame($order->id, $notification->order_id);
        $this->assertSame($item->id, $notification->order_item_id);
    }
}

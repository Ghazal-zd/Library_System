<?php

namespace Tests\Feature;

use App\Models\Book;
use App\Models\BookType;
use App\Models\Order;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class OrderControllerTest extends TestCase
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
     * Build the body of an order request.
     */
    private function orderPayload(array $overrides = []): array
    {
        return array_merge([
            'user_id' => $this->user->id,
            'order_date' => now()->toDateString(),
            'items' => [
                [
                    'book_id' => $this->book->id,
                    'quantity' => 2,
                    'borrow_date' => now()->toDateString(),
                    'due_date' => now()->addDays(7)->toDateString(),
                ],
            ],
        ], $overrides);
    }

    /**
     * Make an order row for the tests.
     */
    private function makeOrder(string $status = Order::STATUS_PENDING, array $attributes = []): Order
    {
        return Order::create(array_merge([
            'user_id' => $this->user->id,
            'status' => $status,
            'payment_status' => Order::PAYMENT_UNPAID,
            'order_date' => now()->toDateString(),
            'total_amount' => 0,
        ], $attributes));
    }

    /**
     * Add one item to an order row.
     */
    private function makeItem(Order $order, array $attributes = []): void
    {
        $order->items()->create(array_merge([
            'book_id' => $this->book->id,
            'quantity' => 2,
            'borrow_date' => now()->toDateString(),
            'due_date' => now()->addDays(7)->toDateString(),
            'daily_price' => 2.5,
            'item_total' => 35,
        ], $attributes));
    }

    /**
     * The list returns orders and filters them by status and user.
     */
    public function test_it_lists_and_filters_orders(): void
    {
        $this->makeOrder(Order::STATUS_PENDING);
        $this->makeOrder(Order::STATUS_COMPLETED, ['payment_status' => Order::PAYMENT_PAID]);

        $this->getJson('/api/orders')
            ->assertOk()
            ->assertJsonCount(2, 'data');

        $this->getJson('/api/orders?status=completed')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.status', Order::STATUS_COMPLETED);

        $this->getJson("/api/orders?user_id={$this->user->id}")
            ->assertOk()
            ->assertJsonCount(2, 'data');

        $this->getJson('/api/orders?search=Nobody')
            ->assertOk()
            ->assertJsonCount(0, 'data');
    }

    /**
     * Creating an order stores its items and calculates the money.
     */
    public function test_it_creates_an_order_and_calculates_the_total(): void
    {
        $response = $this->postJson('/api/orders', $this->orderPayload());

        // 2 copies * 2.5 per day * 7 days = 35
        $response->assertCreated()
            ->assertJsonPath('data.status', Order::STATUS_PENDING)
            ->assertJsonPath('data.total_amount', 35)
            ->assertJsonPath('data.items.0.item_total', 35)
            ->assertJsonPath('data.items.0.daily_price', 2.5)
            ->assertJsonPath('data.items.0.quantity', 2);

        $this->assertDatabaseCount('orders', 1);
        $this->assertDatabaseCount('order_items', 1);
    }

    /**
     * Invalid order data is refused.
     */
    public function test_it_rejects_invalid_order_data(): void
    {
        $this->postJson('/api/orders', [])->assertUnprocessable()
            ->assertJsonValidationErrors(['user_id', 'items']);

        $this->postJson('/api/orders', $this->orderPayload([
            'user_id' => 999,
            'items' => [[
                'book_id' => 999,
                'quantity' => 0,
                'borrow_date' => now()->toDateString(),
                'due_date' => now()->subDay()->toDateString(),
            ]],
        ]))->assertUnprocessable()
            ->assertJsonValidationErrors(['user_id', 'items.0.book_id', 'items.0.quantity', 'items.0.due_date']);

        $this->assertDatabaseCount('orders', 0);
    }

    /**
     * The same book cannot appear twice in one order.
     */
    public function test_it_rejects_a_repeated_book(): void
    {
        $item = $this->orderPayload()['items'][0];

        $this->postJson('/api/orders', $this->orderPayload([
            'items' => [$item, $item],
        ]))->assertUnprocessable()
            ->assertJsonValidationErrors(['items.1.book_id']);
    }

    /**
     * A quantity larger than the stock is refused.
     */
    public function test_it_rejects_a_quantity_above_the_stock(): void
    {
        $this->postJson('/api/orders', $this->orderPayload([
            'items' => [[
                'book_id' => $this->book->id,
                'quantity' => 6,
                'borrow_date' => now()->toDateString(),
                'due_date' => now()->addDays(7)->toDateString(),
            ]],
        ]))->assertUnprocessable()
            ->assertJsonValidationErrors(['items.0.quantity']);
    }

    /**
     * One order is shown with its user and its items.
     */
    public function test_it_shows_an_order(): void
    {
        $order = $this->makeOrder();
        $this->makeItem($order);

        $this->getJson("/api/orders/{$order->id}")
            ->assertOk()
            ->assertJsonPath('data.id', $order->id)
            ->assertJsonPath('data.user.id', $this->user->id)
            ->assertJsonPath('data.items.0.book.title', 'Clean Code');
    }

    /**
     * The payment status can be changed.
     */
    public function test_it_updates_the_payment_status(): void
    {
        $order = $this->makeOrder();

        $this->patchJson("/api/orders/{$order->id}", ['payment_status' => Order::PAYMENT_PAID])
            ->assertOk()
            ->assertJsonPath('data.payment_status', Order::PAYMENT_PAID);
    }

    /**
     * A pending order can be approved.
     */
    public function test_it_approves_a_pending_order(): void
    {
        $order = $this->makeOrder();
        $this->makeItem($order);

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_APPROVED])
            ->assertOk()
            ->assertJsonPath('data.status', Order::STATUS_APPROVED);
    }

    /**
     * A status jump that skips a step is refused.
     */
    public function test_it_refuses_an_invalid_status_change(): void
    {
        $order = $this->makeOrder();
        $this->makeItem($order);

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_COMPLETED])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['status']);

        $this->assertDatabaseHas('orders', ['id' => $order->id, 'status' => Order::STATUS_PENDING]);
    }

    /**
     * Handing out the books lowers the stock.
     */
    public function test_it_reduces_the_stock_when_the_order_is_active(): void
    {
        $order = $this->makeOrder(Order::STATUS_APPROVED);
        $this->makeItem($order, ['quantity' => 2]);

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_ACTIVE])
            ->assertOk();

        $this->assertDatabaseHas('books', ['id' => $this->book->id, 'quantity' => 3]);
    }

    /**
     * The stock is checked again before handing out the books.
     */
    public function test_it_refuses_activation_without_enough_stock(): void
    {
        $order = $this->makeOrder(Order::STATUS_APPROVED);
        $this->makeItem($order, ['quantity' => 2]);

        $this->book->update(['quantity' => 1]);

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_ACTIVE])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['stock']);

        $this->assertDatabaseHas('orders', ['id' => $order->id, 'status' => Order::STATUS_APPROVED]);
    }

    /**
     * Completing an order saves the return date, returns the stock and the fine.
     */
    public function test_it_completes_an_order_and_counts_the_late_fine(): void
    {
        $order = $this->makeOrder(Order::STATUS_ACTIVE);
        $this->makeItem($order, [
            'quantity' => 1,
            'borrow_date' => now()->subDays(6)->toDateString(),
            'due_date' => now()->subDays(2)->toDateString(),
            'item_total' => 10,
        ]);

        $this->book->update(['quantity' => 4]);

        $response = $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_COMPLETED]);

        $response->assertOk()
            ->assertJsonPath('data.status', Order::STATUS_COMPLETED)
            ->assertJsonPath('data.items.0.actual_return_date', now()->toDateString())
            ->assertJsonPath('data.items.0.late_days', 2)
            ->assertJsonPath('data.items.0.fine', 5)
            ->assertJsonPath('data.fine_total', 5);

        $this->assertDatabaseHas('books', ['id' => $this->book->id, 'quantity' => 5]);
    }

    /**
     * Items cannot change after the books are handed out.
     */
    public function test_it_blocks_item_changes_on_an_active_order(): void
    {
        $order = $this->makeOrder(Order::STATUS_ACTIVE);
        $this->makeItem($order);

        $this->postJson("/api/orders/{$order->id}/items", [
            'book_id' => $this->book->id,
            'quantity' => 1,
            'borrow_date' => now()->toDateString(),
            'due_date' => now()->addDays(3)->toDateString(),
        ])->assertUnprocessable()->assertJsonValidationErrors(['order']);
    }

    /**
     * A pending order can be deleted with its items.
     */
    public function test_it_deletes_a_pending_order(): void
    {
        $order = $this->makeOrder();
        $this->makeItem($order);

        $this->deleteJson("/api/orders/{$order->id}")->assertNoContent();

        $this->assertDatabaseMissing('orders', ['id' => $order->id]);
        $this->assertDatabaseCount('order_items', 0);
    }

    /**
     * An order in progress is kept.
     */
    public function test_it_blocks_deleting_a_started_order(): void
    {
        $order = $this->makeOrder(Order::STATUS_ACTIVE);

        $this->deleteJson("/api/orders/{$order->id}")->assertStatus(409);

        $this->assertDatabaseHas('orders', ['id' => $order->id]);
    }

    /**
     * A status change sends one in-app notification to the borrower.
     */
    public function test_it_creates_a_notification_on_a_status_change(): void
    {
        $order = $this->makeOrder();
        $this->makeItem($order);

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_APPROVED])->assertOk();

        $this->assertDatabaseHas('notifications', [
            'user_id' => $this->user->id,
            'order_id' => $order->id,
            'type' => 'order_approved',
        ]);
    }
}

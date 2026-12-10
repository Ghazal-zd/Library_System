<?php

namespace Tests\Feature;

use App\Models\Book;
use App\Models\BookType;
use App\Models\Order;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class OrderItemControllerTest extends TestCase
{
    use RefreshDatabase;

    private User $user;
    private Book $book;
    private Order $order;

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

        $this->order = Order::create([
            'user_id' => $this->user->id,
            'status' => Order::STATUS_PENDING,
            'payment_status' => Order::PAYMENT_UNPAID,
            'order_date' => now()->toDateString(),
            'total_amount' => 0,
        ]);
    }

    /**
     * Add one item to the order and keep the total in sync.
     */
    private function makeItem(array $attributes = []): void
    {
        $this->order->items()->create(array_merge([
            'book_id' => $this->book->id,
            'quantity' => 2,
            'borrow_date' => now()->toDateString(),
            'due_date' => now()->addDays(7)->toDateString(),
            'daily_price' => 2.5,
            'item_total' => 35,
        ], $attributes));

        $this->order->update(['total_amount' => $this->order->items()->sum('item_total')]);
    }

    /**
     * Another book, used for the second item.
     */
    private function makeSecondBook(): Book
    {
        return Book::create([
            'title' => 'Cosmos',
            'book_type_id' => $this->book->book_type_id,
            'author' => 'Carl Sagan',
            'quantity' => 2,
            'daily_price' => 1,
        ]);
    }

    /**
     * The items of one order are listed with their book.
     */
    public function test_it_lists_the_items_of_an_order(): void
    {
        $this->makeItem();

        $this->getJson("/api/orders/{$this->order->id}/items")
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.book.title', 'Clean Code')
            ->assertJsonPath('data.0.item_total', 35);
    }

    /**
     * A new book raises the order total.
     */
    public function test_it_adds_an_item_and_recalculates_the_total(): void
    {
        $this->makeItem();
        $second = $this->makeSecondBook();

        // 2 copies * 1 per day * 2 days = 4
        $this->postJson("/api/orders/{$this->order->id}/items", [
            'book_id' => $second->id,
            'quantity' => 2,
            'borrow_date' => now()->toDateString(),
            'due_date' => now()->addDays(2)->toDateString(),
        ])->assertCreated()
            ->assertJsonPath('data.item_total', 4)
            ->assertJsonPath('data.book.title', 'Cosmos');

        $this->assertDatabaseHas('orders', ['id' => $this->order->id, 'total_amount' => 39]);
    }

    /**
     * A quantity larger than the stock is refused.
     */
    public function test_it_rejects_an_item_above_the_stock(): void
    {
        $second = $this->makeSecondBook();

        $this->postJson("/api/orders/{$this->order->id}/items", [
            'book_id' => $second->id,
            'quantity' => 3,
            'borrow_date' => now()->toDateString(),
            'due_date' => now()->addDays(2)->toDateString(),
        ])->assertUnprocessable()
            ->assertJsonValidationErrors(['quantity']);
    }

    /**
     * An invalid date range is refused.
     */
    public function test_it_rejects_a_due_date_before_the_borrow_date(): void
    {
        $this->postJson("/api/orders/{$this->order->id}/items", [
            'book_id' => $this->book->id,
            'quantity' => 1,
            'borrow_date' => now()->toDateString(),
            'due_date' => now()->subDay()->toDateString(),
        ])->assertUnprocessable()
            ->assertJsonValidationErrors(['due_date']);
    }

    /**
     * An item can be changed and the order total follows.
     */
    public function test_it_updates_an_item(): void
    {
        $this->makeItem();

        $this->patchJson("/api/orders/{$this->order->id}/items/{$this->order->items()->first()->id}", [
            'quantity' => 4,
        ])->assertOk()
            ->assertJsonPath('data.quantity', 4)
            ->assertJsonPath('data.item_total', 70);

        $this->assertDatabaseHas('orders', ['id' => $this->order->id, 'total_amount' => 70]);
    }

    /**
     * The last item cannot be removed.
     */
    public function test_it_blocks_deleting_the_last_item(): void
    {
        $this->makeItem();

        $this->deleteJson("/api/orders/{$this->order->id}/items/{$this->order->items()->first()->id}")
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['order']);
    }

    /**
     * An item can be removed while another one stays.
     */
    public function test_it_deletes_an_item_and_recalculates_the_total(): void
    {
        $second = $this->makeSecondBook();
        $this->makeItem();
        $this->makeItem(['book_id' => $second->id, 'quantity' => 1, 'daily_price' => 1, 'item_total' => 7]);

        $item = $this->order->items()->where('book_id', $second->id)->firstOrFail();

        $this->deleteJson("/api/orders/{$this->order->id}/items/{$item->id}")->assertNoContent();

        $this->assertDatabaseMissing('order_items', ['id' => $item->id]);
        $this->assertDatabaseHas('orders', ['id' => $this->order->id, 'total_amount' => 35]);
    }

    /**
     * An item of another order is refused.
     */
    public function test_it_refuses_an_item_of_another_order(): void
    {
        $this->makeItem();

        $otherOrder = Order::create([
            'user_id' => $this->user->id,
            'status' => Order::STATUS_PENDING,
            'payment_status' => Order::PAYMENT_UNPAID,
            'order_date' => now()->toDateString(),
            'total_amount' => 0,
        ]);

        $item = $this->order->items()->firstOrFail();

        $this->deleteJson("/api/orders/{$otherOrder->id}/items/{$item->id}")
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['item']);
    }
}

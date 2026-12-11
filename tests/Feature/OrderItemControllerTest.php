<?php

namespace Tests\Feature;

use App\Models\Book;
use App\Models\BookType;
use App\Models\Order;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class OrderItemControllerTest extends TestCase
{
    use RefreshDatabase;

    private User $manager;

    private User $borrower;

    private Book $book;

    private Order $order;

    protected function setUp(): void
    {
        parent::setUp();

        $this->manager = User::factory()->manager()->create();
        $this->borrower = User::factory()->create();

        $bookType = BookType::create(['name' => 'Novel']);
        $this->book = Book::create([
            'title' => 'Clean Code',
            'book_type_id' => $bookType->id,
            'author' => 'Robert Martin',
            'quantity' => 5,
            'daily_price' => 2.5,
        ]);

        $this->order = Order::create([
            'user_id' => $this->borrower->id,
            'status' => Order::STATUS_PENDING,
            'payment_status' => Order::PAYMENT_UNPAID,
            'order_date' => now()->toDateString(),
            'total_amount' => 0,
        ]);

        Sanctum::actingAs($this->manager);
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

        $this->postJson("/api/orders/{$this->order->id}/items", [
            'book_id' => $second->id,
            'quantity' => 2,
            'borrow_date' => now()->toDateString(),
            'due_date' => now()->addDays(2)->toDateString(),
        ])
            ->assertCreated()
            ->assertJsonPath('data.item_total', 4);

        $this->assertEquals(39, $this->order->fresh()->total_amount);
    }

    /**
     * Changing the quantity recalculates the item and the order totals.
     */
    public function test_it_updates_an_item_and_recalculates_the_total(): void
    {
        $this->makeItem();
        $item = $this->order->items()->firstOrFail();

        $this->patchJson("/api/orders/{$this->order->id}/items/{$item->id}", [
            'quantity' => 1,
            'borrow_date' => now()->toDateString(),
            'due_date' => now()->addDays(7)->toDateString(),
        ])
            ->assertOk()
            ->assertJsonPath('data.quantity', 1)
            ->assertJsonPath('data.item_total', 17.5);

        $this->assertEquals(17.5, $this->order->fresh()->total_amount);
    }

    /**
     * Removing a book lowers the order total.
     */
    public function test_it_deletes_an_item_and_recalculates_the_total(): void
    {
        $this->makeItem();
        $second = $this->makeSecondBook();

        $this->postJson("/api/orders/{$this->order->id}/items", [
            'book_id' => $second->id,
            'quantity' => 2,
            'borrow_date' => now()->toDateString(),
            'due_date' => now()->addDays(2)->toDateString(),
        ])->assertCreated();

        $newItem = $this->order->items()->where('book_id', $second->id)->firstOrFail();

        $this->deleteJson("/api/orders/{$this->order->id}/items/{$newItem->id}")->assertNoContent();

        $this->assertEquals(35, $this->order->fresh()->total_amount);
    }

    /**
     * The last item cannot be removed.
     */
    public function test_it_keeps_the_last_item(): void
    {
        $this->makeItem();
        $item = $this->order->items()->firstOrFail();

        $this->deleteJson("/api/orders/{$this->order->id}/items/{$item->id}")->assertUnprocessable();
    }

    /**
     * An item cannot be changed through another order.
     */
    public function test_it_rejects_an_item_from_another_order(): void
    {
        $this->makeItem();
        $item = $this->order->items()->firstOrFail();

        $otherOrder = Order::create([
            'user_id' => $this->borrower->id,
            'status' => Order::STATUS_PENDING,
            'payment_status' => Order::PAYMENT_UNPAID,
            'order_date' => now()->toDateString(),
            'total_amount' => 0,
        ]);

        $this->patchJson("/api/orders/{$otherOrder->id}/items/{$item->id}", [
            'quantity' => 1,
        ])->assertUnprocessable();
    }

    /**
     * Borrowers cannot manage the books of an order.
     */
    public function test_it_forbids_borrowers(): void
    {
        $this->makeItem();
        $item = $this->order->items()->firstOrFail();

        Sanctum::actingAs($this->borrower);

        $this->getJson("/api/orders/{$this->order->id}/items")->assertForbidden();
        $this->patchJson("/api/orders/{$this->order->id}/items/{$item->id}", ['quantity' => 1])->assertForbidden();
    }
}

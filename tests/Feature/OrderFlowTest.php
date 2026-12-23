<?php

namespace Tests\Feature;

use App\Models\Book;
use App\Models\BookType;
use App\Models\Notification;
use App\Models\Order;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class OrderFlowTest extends TestCase
{
    use RefreshDatabase;

    private User $manager;

    private User $borrower;

    private Book $book;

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
    }

    /**
     * The payload the Flutter cart sends.
     */
    private function payload(array $overrides = []): array
    {
        return array_merge([
            'items' => [[
                'book_id' => $this->book->id,
                'quantity' => 2,
                'due_date' => '2026-01-17',
            ]],
            'delivery_address' => 'Main street, Damascus',
            'delivery_phone' => '0999999999',
            'payment_method' => 'cash',
        ], $overrides);
    }

    /**
     * Create the order as the borrower and return it.
     */
    private function createOrder(): Order
    {
        $this->travelTo(Carbon::parse('2026-01-10 10:00'));
        Sanctum::actingAs($this->borrower);

        $this->postJson('/api/orders', $this->payload())
            ->assertCreated()
            ->assertJsonPath('data.status', Order::STATUS_PENDING)
            ->assertJsonPath('data.payment_status', Order::PAYMENT_UNPAID);

        return Order::firstOrFail();
    }

    /**
     * A borrower creates an order and the server calculates the price.
     */
    public function test_the_borrower_creates_an_order(): void
    {
        $order = $this->createOrder();

        // 2 copies * 2.5 per day * 8 days (the return day is included) = 40
        $this->assertEquals(40, $order->total_amount);
        $this->assertSame($this->borrower->id, $order->user_id);
        $this->assertSame('Main street, Damascus', $order->delivery_address);

        $this->assertDatabaseHas('notifications', [
            'user_id' => $this->manager->id,
            'order_id' => $order->id,
            'type' => Notification::TYPE_ORDER_CREATED,
        ]);
    }

    /**
     * Handing out lowers the stock, completing puts it back.
     */
    public function test_approving_and_completing_change_the_stock(): void
    {
        $order = $this->createOrder();

        Sanctum::actingAs($this->manager);

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_APPROVED])
            ->assertOk()
            ->assertJsonPath('data.status', Order::STATUS_APPROVED);

        $this->assertSame(5, $this->book->fresh()->quantity);

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_ACTIVE])->assertOk();

        $this->assertSame(3, $this->book->fresh()->quantity);

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_COMPLETED])
            ->assertOk();

        $this->assertSame(5, $this->book->fresh()->quantity);
        $this->assertNotNull($order->items()->firstOrFail()->actual_return_date);
    }

    /**
     * Adding an item after approval must not create extra copies when the order completes.
     */
    public function test_adding_an_item_after_approval_does_not_inflate_stock(): void
    {
        $order = $this->createOrder();

        Sanctum::actingAs($this->manager);
        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_APPROVED])->assertOk();

        $this->postJson("/api/orders/{$order->id}/items", [
            'book_id' => $this->book->id,
            'quantity' => 1,
            'borrow_date' => '2026-01-10',
            'due_date' => '2026-01-17',
        ])->assertCreated();

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_ACTIVE])->assertOk();
        $this->assertSame(2, $this->book->fresh()->quantity);

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_COMPLETED])->assertOk();
        $this->assertSame(5, $this->book->fresh()->quantity);
    }

    /**
     * Deleting an item after approval restores the full stock on completion.
     */
    public function test_deleting_an_item_after_approval_restores_the_full_stock(): void
    {
        $secondBook = Book::create([
            'title' => 'Cosmos',
            'book_type_id' => $this->book->book_type_id,
            'author' => 'Carl Sagan',
            'quantity' => 3,
            'daily_price' => 1,
        ]);

        $this->travelTo(Carbon::parse('2026-01-10 10:00'));
        Sanctum::actingAs($this->borrower);

        $this->postJson('/api/orders', $this->payload([
            'items' => [
                ['book_id' => $this->book->id, 'quantity' => 2, 'due_date' => '2026-01-17'],
                ['book_id' => $secondBook->id, 'quantity' => 1, 'due_date' => '2026-01-17'],
            ],
        ]))->assertCreated();

        $order = Order::firstOrFail();
        $item = $order->items()->where('book_id', $secondBook->id)->firstOrFail();

        Sanctum::actingAs($this->manager);
        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_APPROVED])->assertOk();
        $this->deleteJson("/api/orders/{$order->id}/items/{$item->id}")->assertNoContent();

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_ACTIVE])->assertOk();
        $this->assertSame(3, $this->book->fresh()->quantity);
        $this->assertSame(3, $secondBook->fresh()->quantity);

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_COMPLETED])->assertOk();
        $this->assertSame(5, $this->book->fresh()->quantity);
        $this->assertSame(3, $secondBook->fresh()->quantity);
    }

    /**
     * The manager changes the payment status and the borrower is notified.
     */
    public function test_the_manager_changes_the_payment_status(): void
    {
        $order = $this->createOrder();

        Sanctum::actingAs($this->manager);

        $this->patchJson("/api/orders/{$order->id}/payment", ['payment_status' => Order::PAYMENT_PAID])
            ->assertOk()
            ->assertJsonPath('data.payment_status', Order::PAYMENT_PAID);

        $this->assertDatabaseHas('notifications', [
            'user_id' => $this->borrower->id,
            'order_id' => $order->id,
            'type' => Notification::TYPE_PAYMENT_STATUS,
        ]);
    }

    /**
     * The borrower cannot approve their own order.
     */
    public function test_the_borrower_cannot_approve_the_order(): void
    {
        $order = $this->createOrder();

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_APPROVED])
            ->assertUnprocessable();

        $this->assertSame(Order::STATUS_PENDING, $order->fresh()->status);
    }

    /**
     * The borrower confirms the receipt and then the return.
     */
    public function test_the_borrower_confirms_receipt_and_return(): void
    {
        $order = $this->createOrder();

        Sanctum::actingAs($this->manager);
        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_APPROVED])->assertOk();

        Sanctum::actingAs($this->borrower);
        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_ACTIVE])
            ->assertOk()
            ->assertJsonPath('data.status', Order::STATUS_ACTIVE);

        $this->patchJson("/api/orders/{$order->id}/status", ['status' => Order::STATUS_COMPLETED])
            ->assertOk()
            ->assertJsonPath('data.status', Order::STATUS_COMPLETED);
    }

    /**
     * A borrower sees their own orders only, the manager sees all.
     */
    public function test_the_order_list_is_scoped_by_role(): void
    {
        $order = $this->createOrder();

        $otherBorrower = User::factory()->create();
        Sanctum::actingAs($otherBorrower);

        $this->getJson('/api/orders')->assertOk()->assertJsonCount(0, 'data');

        Sanctum::actingAs($this->manager);
        $this->getJson('/api/orders')->assertOk()->assertJsonCount(1, 'data');

        Sanctum::actingAs($this->borrower);
        $this->getJson('/api/orders')->assertOk()->assertJsonPath('data.0.id', $order->id);
    }

    /**
     * Another borrower cannot open the order.
     */
    public function test_another_borrower_cannot_open_the_order(): void
    {
        $order = $this->createOrder();

        Sanctum::actingAs(User::factory()->create());

        $this->getJson("/api/orders/{$order->id}")->assertForbidden();
    }
}

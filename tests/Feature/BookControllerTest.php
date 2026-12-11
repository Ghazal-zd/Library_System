<?php

namespace Tests\Feature;

use App\Models\Book;
use App\Models\BookType;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class BookControllerTest extends TestCase
{
    use RefreshDatabase;

    /**
     * Create a book type row for the tests.
     */
    private function makeBookType(string $name = 'Novel'): BookType
    {
        return BookType::create(['name' => $name]);
    }

    /**
     * Create a book row for the tests.
     */
    private function makeBook(BookType $bookType, array $attributes = []): Book
    {
        return Book::create(array_merge([
            'title' => 'Clean Code',
            'book_type_id' => $bookType->id,
            'author' => 'Robert Martin',
            'quantity' => 3,
            'daily_price' => 2.5,
            'description' => 'A book about clean code.',
        ], $attributes));
    }

    /**
     * The list returns books with their type.
     */
    public function test_it_lists_books(): void
    {
        $bookType = $this->makeBookType();
        $this->makeBook($bookType);
        $this->makeBook($bookType, ['title' => 'Refactoring']);

        $response = $this->getJson('/api/books');

        $response->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.book_type.name', 'Novel');
    }

    /**
     * The search covers the title, the author and the category name.
     */
    public function test_it_searches_books_by_title_author_or_category(): void
    {
        $novel = $this->makeBookType('Novel');
        $science = $this->makeBookType('Science');
        $this->makeBook($novel);
        $this->makeBook($science, ['title' => 'Cosmos', 'author' => 'Carl Sagan']);

        $this->getJson('/api/books?search=Clean')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.title', 'Clean Code');

        $this->getJson('/api/books?search=Sagan')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.title', 'Cosmos');

        $this->getJson('/api/books?search=Science')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.title', 'Cosmos');
    }

    /**
     * The list filters by category and by availability.
     */
    public function test_it_filters_books_by_type_and_availability(): void
    {
        $novel = $this->makeBookType('Novel');
        $science = $this->makeBookType('Science');
        $this->makeBook($novel);
        $this->makeBook($science, ['title' => 'Empty Book', 'quantity' => 0]);

        $this->getJson("/api/books?book_type_id={$science->id}")
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.title', 'Empty Book');

        $this->getJson('/api/books?available=1')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.title', 'Clean Code');

        $this->getJson('/api/books?in_stock=1')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.title', 'Clean Code');
    }

    /**
     * The app can sort the catalogue by title and price.
     */
    public function test_it_sorts_books_for_the_mobile_app(): void
    {
        $bookType = $this->makeBookType();
        $this->makeBook($bookType, ['title' => 'Beta', 'daily_price' => 1]);
        $this->makeBook($bookType, ['title' => 'Alpha', 'daily_price' => 3]);

        $this->getJson('/api/books?sort=title')
            ->assertOk()
            ->assertJsonPath('data.0.title', 'Alpha');

        $this->getJson('/api/books?sort=price_asc')
            ->assertOk()
            ->assertJsonPath('data.0.title', 'Beta');

        $this->getJson('/api/books?sort=price_desc')
            ->assertOk()
            ->assertJsonPath('data.0.title', 'Alpha');
    }

    /**
     * A new book can be created by a manager.
     */
    public function test_it_creates_a_book(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());

        $bookType = $this->makeBookType();

        $response = $this->postJson('/api/books', [
            'title' => 'The Hobbit',
            'book_type_id' => $bookType->id,
            'author' => 'Tolkien',
            'quantity' => 4,
            'daily_price' => 3,
            'description' => 'Fantasy novel.',
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.title', 'The Hobbit')
            ->assertJsonPath('data.quantity', 4)
            ->assertJsonPath('data.is_available', true)
            ->assertJsonPath('data.book_type.name', 'Novel');

        $this->assertDatabaseHas('books', ['title' => 'The Hobbit', 'book_type_id' => $bookType->id]);
    }

    /**
     * Invalid data is rejected, including a book type that does not exist.
     */
    public function test_it_rejects_invalid_book_data(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());

        $this->postJson('/api/books', [
            'title' => '',
            'book_type_id' => 999,
            'author' => '',
            'quantity' => -1,
            'daily_price' => 'free',
        ])->assertUnprocessable()
            ->assertJsonValidationErrors(['title', 'book_type_id', 'author', 'quantity', 'daily_price']);

        $this->assertDatabaseCount('books', 0);
    }

    /**
     * The details of one book can be shown.
     */
    public function test_it_shows_a_book(): void
    {
        $book = $this->makeBook($this->makeBookType());

        $this->getJson("/api/books/{$book->id}")
            ->assertOk()
            ->assertJsonPath('data.id', $book->id)
            ->assertJsonPath('data.title', 'Clean Code')
            ->assertJsonPath('data.book_type.name', 'Novel');
    }

    /**
     * A book can be updated, including a partial update.
     */
    public function test_it_updates_a_book(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());
        $book = $this->makeBook($this->makeBookType());

        $this->putJson("/api/books/{$book->id}", [
            'title' => 'Clean Code 2nd',
            'author' => 'Robert C. Martin',
            'quantity' => 10,
            'daily_price' => 4.75,
        ])->assertOk()
            ->assertJsonPath('data.title', 'Clean Code 2nd')
            ->assertJsonPath('data.quantity', 10);

        $this->patchJson("/api/books/{$book->id}", ['quantity' => 0])
            ->assertOk()
            ->assertJsonPath('data.quantity', 0)
            ->assertJsonPath('data.is_available', false);

        $this->assertDatabaseHas('books', ['id' => $book->id, 'quantity' => 0, 'daily_price' => 4.75]);
    }

    /**
     * A book with no orders can be deleted.
     */
    public function test_it_deletes_a_book(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());
        $book = $this->makeBook($this->makeBookType());

        $this->deleteJson("/api/books/{$book->id}")->assertNoContent();
        $this->assertDatabaseMissing('books', ['id' => $book->id]);
    }

    /**
     * A book used in an order is kept.
     */
    public function test_it_blocks_deleting_a_book_used_in_orders(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());
        $book = $this->makeBook($this->makeBookType());
        $user = User::factory()->create();

        $order = Order::forceCreate([
            'user_id' => $user->id,
            'status' => 'pending',
            'payment_status' => 'unpaid',
            'order_date' => now()->toDateString(),
            'total_amount' => 5,
        ]);

        OrderItem::forceCreate([
            'order_id' => $order->id,
            'book_id' => $book->id,
            'quantity' => 1,
            'borrow_date' => now()->toDateString(),
            'due_date' => now()->addWeek()->toDateString(),
            'daily_price' => 2.5,
            'item_total' => 2.5,
        ]);

        $this->deleteJson("/api/books/{$book->id}")->assertStatus(409);
        $this->assertDatabaseHas('books', ['id' => $book->id]);
    }
}

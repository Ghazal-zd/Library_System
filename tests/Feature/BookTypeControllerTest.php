<?php

namespace Tests\Feature;

use App\Models\Book;
use App\Models\BookType;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class BookTypeControllerTest extends TestCase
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
     * The list endpoint returns the book types.
     */
    public function test_it_lists_book_types(): void
    {
        $this->makeBookType('Novel');
        $this->makeBookType('Science');

        $response = $this->getJson('/api/book-types');

        $response->assertOk()->assertJsonCount(2, 'data');
        $response->assertJsonPath('data.0.name', 'Novel');
        $response->assertJsonPath('data.0.books_count', 0);
    }

    /**
     * The list endpoint filters by name.
     */
    public function test_it_searches_book_types_by_name(): void
    {
        $this->makeBookType('Novel');
        $this->makeBookType('Science');

        $response = $this->getJson('/api/book-types?search=Sci');

        $response->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Science');
    }

    /**
     * A new book type can be created.
     */
    public function test_it_creates_a_book_type(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());

        $response = $this->postJson('/api/book-types', ['name' => 'History']);

        $response->assertCreated()->assertJsonPath('data.name', 'History');
        $this->assertDatabaseHas('book_types', ['name' => 'History']);
    }

    /**
     * The name is required and must be unique.
     */
    public function test_it_rejects_invalid_book_type_data(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());
        $this->makeBookType('Novel');

        $this->postJson('/api/book-types', ['name' => ''])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['name']);

        $this->postJson('/api/book-types', ['name' => 'Novel'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['name']);
    }

    /**
     * A single book type can be shown.
     */
    public function test_it_shows_a_book_type(): void
    {
        $bookType = $this->makeBookType();

        $this->getJson("/api/book-types/{$bookType->id}")
            ->assertOk()
            ->assertJsonPath('data.id', $bookType->id)
            ->assertJsonPath('data.name', 'Novel');
    }

    /**
     * A book type can be renamed, and it keeps its own name.
     */
    public function test_it_updates_a_book_type(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());
        $bookType = $this->makeBookType();

        $this->putJson("/api/book-types/{$bookType->id}", ['name' => 'Drama'])
            ->assertOk()
            ->assertJsonPath('data.name', 'Drama');

        $this->putJson("/api/book-types/{$bookType->id}", ['name' => 'Drama'])
            ->assertOk();

        $this->assertDatabaseHas('book_types', ['id' => $bookType->id, 'name' => 'Drama']);
    }

    /**
     * A book type with no books can be deleted.
     */
    public function test_it_deletes_a_book_type(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());
        $bookType = $this->makeBookType();

        $this->deleteJson("/api/book-types/{$bookType->id}")->assertNoContent();
        $this->assertDatabaseMissing('book_types', ['id' => $bookType->id]);
    }

    /**
     * A book type that still has books is kept.
     */
    public function test_it_blocks_deleting_a_book_type_with_books(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());
        $bookType = $this->makeBookType();

        Book::create([
            'title' => 'Some Book',
            'book_type_id' => $bookType->id,
            'author' => 'Some Author',
            'quantity' => 2,
            'daily_price' => 1.5,
        ]);

        $this->deleteJson("/api/book-types/{$bookType->id}")->assertStatus(409);
        $this->assertDatabaseHas('book_types', ['id' => $bookType->id]);
    }
}

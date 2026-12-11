<?php

namespace App\Http\Controllers;

use App\Http\Requests\StoreBookRequest;
use App\Http\Requests\UpdateBookRequest;
use App\Http\Resources\BookResource;
use App\Models\Book;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\Rule;

class BookController extends Controller
{
    /**
     * List books with the filters used by the mobile app:
     * search (title, author or category name), book_type_id,
     * availability and sorting.
     */
    public function ListOfBooks(Request $request): AnonymousResourceCollection
    {
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'book_type_id' => ['nullable', 'integer', 'exists:book_types,id'],
            'in_stock' => ['nullable', 'boolean'],
            'available' => ['nullable', 'boolean'],
            'sort' => ['nullable', Rule::in(['latest', 'title', 'price_asc', 'price_desc'])],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:50'],
        ]);

        $query = Book::query()
            ->with('bookType')
            ->when(! empty($filters['search']), function ($query) use ($filters) {
                $search = trim($filters['search']);
                $query->where(fn ($inner) => $inner
                    ->where('title', 'like', "%{$search}%")
                    ->orWhere('author', 'like', "%{$search}%")
                    ->orWhereHas('bookType', fn ($type) => $type->where('name', 'like', "%{$search}%")));
            })
            ->when(! empty($filters['book_type_id']), fn ($query) => $query->where('book_type_id', $filters['book_type_id']))
            // "in_stock" is the name used by the Flutter app; "available" is
            // kept as an alias for backwards compatibility with old clients.
            ->when($request->boolean('in_stock') || $request->boolean('available'), fn ($query) => $query->where('quantity', '>', 0));

        match ($filters['sort'] ?? 'latest') {
            'title' => $query->orderBy('title'),
            'price_asc' => $query->orderBy('daily_price'),
            'price_desc' => $query->orderByDesc('daily_price'),
            default => $query->latest(),
        };

        $books = $query->paginate($filters['per_page'] ?? 12);

        $this->markFavorites($request, $books->getCollection());

        return BookResource::collection($books);
    }

    /**
     * Create a new book (manager task).
     */
    public function AddNewBook(StoreBookRequest $request): JsonResponse
    {
        $book = Book::create($request->validated());

        return (new BookResource($book->load('bookType')))
            ->response()
            ->setStatusCode(201);
    }

    /**
     * Show the details of one book.
     */
    public function ShowBook(Request $request, Book $book): BookResource
    {
        $book->load('bookType');
        $this->markFavorites($request, [$book]);

        return new BookResource($book);
    }

    /**
     * Update the given book.
     */
    public function UpdateBook(UpdateBookRequest $request, Book $book): BookResource
    {
        $book->update($request->validated());

        return new BookResource($book->load('bookType'));
    }

    /**
     * Delete the given book.
     * A book that appears in borrow orders is kept, because orders reference it.
     */
    public function DeleteBook(Book $book): JsonResponse
    {
        if ($book->orderItems()->exists()) {
            return response()->json([
                'message' => 'This book is used in borrow orders and cannot be deleted.',
            ], 409);
        }

        $book->delete();

        return response()->json(status: 204);
    }

    /**
     * Add the "is_favorite" flag for the authenticated borrower, when a token
     * is present. The catalogue itself stays public for guests.
     *
     * @param  iterable<int, Book>  $books
     */
    private function markFavorites(Request $request, iterable $books): void
    {
        $user = $request->user('sanctum');

        if (! $user) {
            return;
        }

        $favoriteIds = $user->favorites()->pluck('book_id')->all();

        foreach ($books as $book) {
            $book->is_favorite = in_array($book->id, $favoriteIds, true);
        }
    }
}

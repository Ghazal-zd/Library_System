<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\BookResource;
use App\Models\Book;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class BookController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $user = $request->user('sanctum');

        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'book_type_id' => ['nullable', 'integer', 'exists:book_types,id'],
            'in_stock' => ['nullable', 'boolean'],
            'sort' => ['nullable', Rule::in(['latest', 'title', 'price_asc', 'price_desc'])],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:50'],
        ]);

        $query = Book::query()->with('bookType');

        if (! empty($filters['search'])) {
            $search = trim($filters['search']);
            $query->where(function ($q) use ($search) {
                $q->where('title', 'like', "%{$search}%")
                    ->orWhere('author', 'like', "%{$search}%")
                    ->orWhereHas('bookType', fn ($type) => $type->where('name', 'like', "%{$search}%"));
            });
        }

        if (! empty($filters['book_type_id'])) {
            $query->where('book_type_id', $filters['book_type_id']);
        }

        if (! empty($filters['in_stock'])) {
            $query->where('quantity', '>', 0);
        }

        match ($filters['sort'] ?? 'latest') {
            'title' => $query->orderBy('title'),
            'price_asc' => $query->orderBy('daily_price'),
            'price_desc' => $query->orderByDesc('daily_price'),
            default => $query->latest(),
        };

        if ($user) {
            $query->withExists([
                'favorites as is_favorite' => fn ($q) => $q->where('user_id', $user->id),
            ]);
        }

        $books = $query->paginate($filters['per_page'] ?? 12);

        return response()->json([
            'data' => BookResource::collection($books->items()),
            'meta' => [
                'current_page' => $books->currentPage(),
                'last_page' => $books->lastPage(),
                'per_page' => $books->perPage(),
                'total' => $books->total(),
            ],
        ]);
    }

    public function show(Book $book): JsonResponse
    {
        $book->load('bookType');

        $user = request()->user('sanctum');

        if ($user) {
            $book->is_favorite = $book->favorites()->where('user_id', $user->id)->exists();
        }

        return response()->json(['data' => new BookResource($book)]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $this->validated($request);

        $book = Book::create($data);
        $book->load('bookType');

        return response()->json(['data' => new BookResource($book)], 201);
    }

    public function update(Request $request, Book $book): JsonResponse
    {
        $data = $this->validated($request, $book);

        $book->update($data);
        $book->load('bookType');

        return response()->json(['data' => new BookResource($book)]);
    }

    public function destroy(Book $book): JsonResponse
    {
        if ($book->orderItems()->exists()) {
            return response()->json([
                'message' => 'This book has borrowing history and cannot be deleted. Set its quantity to zero instead.',
            ], 422);
        }

        $book->delete();

        return response()->json(['message' => 'Book deleted successfully.']);
    }

    /**
     * @return array<string, mixed>
     */
    private function validated(Request $request, ?Book $book = null): array
    {
        return $request->validate([
            'title' => ['required', 'string', 'max:150'],
            'author' => ['required', 'string', 'max:120'],
            'book_type_id' => ['required', 'integer', 'exists:book_types,id'],
            'quantity' => ['required', 'integer', 'min:0', 'max:100000'],
            'daily_price' => ['required', 'numeric', 'min:0', 'max:999999'],
            'description' => ['nullable', 'string', 'max:5000'],
        ]);
    }
}

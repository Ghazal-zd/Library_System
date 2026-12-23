<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\BookResource;
use App\Models\Book;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class FavoriteController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $books = Book::query()
            ->with('bookType')
            ->whereHas('favorites', fn ($q) => $q->where('user_id', $request->user()->id))
            ->latest()
            ->get();

        $books->each->setAttribute('is_favorite', true);

        return response()->json([
            'data' => BookResource::collection($books),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'book_id' => ['required', 'integer', 'exists:books,id'],
        ]);

        $request->user()->favorites()->firstOrCreate([
            'book_id' => $data['book_id'],
        ]);

        return response()->json([
            'message' => 'Book added to favorites.',
            'is_favorite' => true,
        ], 201);
    }

    public function destroy(Request $request, Book $book): JsonResponse
    {
        $request->user()->favorites()->where('book_id', $book->id)->delete();

        return response()->json([
            'message' => 'Book removed from favorites.',
            'is_favorite' => false,
        ]);
    }
}

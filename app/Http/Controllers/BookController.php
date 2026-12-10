<?php

namespace App\Http\Controllers;

use App\Http\Requests\StoreBookRequest;
use App\Http\Requests\UpdateBookRequest;
use App\Http\Resources\BookResource;
use App\Models\Book;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class BookController extends Controller
{
    /**
     * List books with filters used by the frontend:
     * search (title, author or category name), book_type_id and available only.
     */
    public function ListOfBooks(Request $request): AnonymousResourceCollection
    {
        $books = Book::query()
            ->with('bookType')
            ->when($request->filled('search'), function ($query) use ($request) {
                $search = $request->input('search');
                $query->where(fn ($inner) => $inner
                    ->where('title', 'like', "%{$search}%")
                    ->orWhere('author', 'like', "%{$search}%")
                    ->orWhereHas('bookType', fn ($type) => $type->where('name', 'like', "%{$search}%")));
            })
            ->when($request->filled('book_type_id'), fn ($query) => $query->where('book_type_id', $request->input('book_type_id')))
            ->when($request->boolean('available'), fn ($query) => $query->where('quantity', '>', 0))
            ->latest()
            ->paginate(15);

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
    public function ShowBook(Book $book): BookResource
    {
        return new BookResource($book->load('bookType'));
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
}

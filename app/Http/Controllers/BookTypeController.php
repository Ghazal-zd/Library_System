<?php

namespace App\Http\Controllers;

use App\Http\Requests\StoreBookTypeRequest;
use App\Http\Requests\UpdateBookTypeRequest;
use App\Http\Resources\BookTypeResource;
use App\Models\BookType;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class BookTypeController extends Controller
{
    /**
     * List all book types (categories), sorted by name.
     */
    public function ListOfBookTypes(Request $request): AnonymousResourceCollection
    {
        $perPage = (int) $request->input('per_page', 15);
        $perPage = max(1, min($perPage, 50));

        $bookTypes = BookType::query()
            ->withCount('books')
            ->when($request->filled('search'), fn ($query) => $query->where('name', 'like', "%{$request->input('search')}%"))
            ->orderBy('name')
            ->paginate($perPage);

        return BookTypeResource::collection($bookTypes);
    }

    /**
     * Create a new book type.
     */
    public function CreateBookType(StoreBookTypeRequest $request): JsonResponse
    {
        $bookType = BookType::create($request->validated());

        return (new BookTypeResource($bookType))
            ->response()
            ->setStatusCode(201);
    }

    /**
     * Show one book type.
     */
    public function ShowBookType(BookType $bookType): BookTypeResource
    {
        $bookType->loadCount('books');

        return new BookTypeResource($bookType);
    }

    /**
     * Update the given book type.
     */
    public function UpdateBookType(UpdateBookTypeRequest $request, BookType $bookType): BookTypeResource
    {
        $bookType->update($request->validated());

        return new BookTypeResource($bookType);
    }

    /**
     * Delete the given book type.
     * A type that still has books is kept, because books reference it.
     */
    public function DeleteBookType(BookType $bookType): JsonResponse
    {
        if ($bookType->books()->exists()) {
            return response()->json([
                'message' => 'This book type has books and cannot be deleted.',
            ], 409);
        }

        $bookType->delete();

        return response()->json(status: 204);
    }
}

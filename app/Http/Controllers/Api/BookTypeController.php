<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\BookTypeResource;
use App\Models\BookType;
use Illuminate\Http\JsonResponse;

class BookTypeController extends Controller
{
    public function index(): JsonResponse
    {
        $types = BookType::query()
            ->withCount('books')
            ->orderBy('name')
            ->get();

        return response()->json([
            'data' => BookTypeResource::collection($types),
        ]);
    }
}

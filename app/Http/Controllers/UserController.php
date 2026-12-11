<?php

namespace App\Http\Controllers;

use App\Http\Requests\StoreUserRequest;
use App\Http\Requests\UpdateUserRequest;
use App\Http\Resources\UserResource;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class UserController extends Controller
{
    /**
     * List users with an optional filter by role and name.
     */
    public function ListOfUsers(Request $request): AnonymousResourceCollection
    {
        $perPage = (int) $request->input('per_page', 15);
        $perPage = max(1, min($perPage, 50));

        $users = User::query()
            ->when($request->filled('role'), fn ($query) => $query->where('role', $request->input('role')))
            ->when($request->filled('search'), function ($query) use ($request) {
                $search = $request->input('search');
                $query->where(fn ($inner) => $inner
                    ->where('full_name', 'like', "%{$search}%")
                    ->orWhere('phone', 'like', "%{$search}%"));
            })
            ->latest()
            ->paginate($perPage);

        return UserResource::collection($users);
    }

    /**
     * Create a new user (borrower or manager).
     * The password is hashed by the model cast.
     */
    public function CreateUser(StoreUserRequest $request): JsonResponse
    {
        $user = User::create($request->validated());

        return (new UserResource($user))
            ->response()
            ->setStatusCode(201);
    }

    /**
     * Show one user.
     */
    public function ShowUser(User $user): UserResource
    {
        return new UserResource($user);
    }

    /**
     * Update the given user fields.
     */
    public function UpdateUser(UpdateUserRequest $request, User $user): UserResource
    {
        $user->update($request->validated());

        return new UserResource($user);
    }

    /**
     * Delete the given user.
     * Users with borrow orders are kept because orders reference them.
     */
    public function DeleteUser(User $user): JsonResponse
    {
        if ($user->orders()->exists()) {
            return response()->json([
                'message' => 'This user has borrow orders and cannot be deleted.',
            ], 409);
        }

        $user->delete();

        return response()->json(status: 204);
    }
}

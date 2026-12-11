<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\NotificationResource;
use App\Models\Notification;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NotificationController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $filters = $request->validate([
            'unread' => ['nullable', 'boolean'],
        ]);

        $query = $request->user()->notifications()->latest();

        if (! empty($filters['unread'])) {
            $query->whereNull('read_at');
        }

        return response()->json([
            'data' => NotificationResource::collection($query->get()),
            'meta' => [
                'unread_count' => $request->user()->notifications()->whereNull('read_at')->count(),
            ],
        ]);
    }

    public function markRead(Request $request, Notification $notification): JsonResponse
    {
        $this->authorizeOwner($request, $notification);

        $notification->update(['read_at' => $notification->read_at ?? now()]);

        return response()->json([
            'data' => new NotificationResource($notification),
        ]);
    }

    public function markAllRead(Request $request): JsonResponse
    {
        $request->user()->notifications()->whereNull('read_at')->update(['read_at' => now()]);

        return response()->json(['message' => 'All notifications marked as read.']);
    }

    private function authorizeOwner(Request $request, Notification $notification): void
    {
        abort_unless($notification->user_id === $request->user()->id, 403, 'This notification does not belong to you.');
    }
}

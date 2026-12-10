<?php

namespace App\Http\Controllers;

use App\Http\Resources\NotificationResource;
use App\Models\Notification;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class NotificationController extends Controller
{
    /**
     * List the notifications of one user, newest first.
     * Optional filters: ?unread=1, ?type=overdue, ?per_page=15
     */
    public function ListOfUserNotifications(Request $request, User $user): AnonymousResourceCollection
    {
        $perPage = min(50, max(1, $request->integer('per_page', 15)));

        $notifications = $user->notifications()
            ->when($request->boolean('unread'), fn ($query) => $query->unread())
            ->when($request->filled('type'), fn ($query) => $query->where('type', $request->input('type')))
            // id breaks the tie when two rows share the same second.
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->paginate($perPage);

        return NotificationResource::collection($notifications);
    }

    /**
     * Number the client shows on the bell icon.
     */
    public function CountOfUnreadUserNotifications(User $user): JsonResponse
    {
        return response()->json([
            'unread_count' => $user->notifications()->unread()->count(),
        ]);
    }

    /**
     * Show one notification.
     */
    public function ShowNotification(Notification $notification): NotificationResource
    {
        return new NotificationResource($notification);
    }

    /**
     * Mark one notification as read. Calling it again changes nothing.
     */
    public function MarkNotificationAsRead(Notification $notification): NotificationResource
    {
        $notification->markAsRead();

        return new NotificationResource($notification);
    }

    /**
     * Mark every unread notification of one user as read.
     */
    public function MarkAllUserNotificationsAsRead(User $user): JsonResponse
    {
        $updated = $user->notifications()
            ->unread()
            ->update(['read_at' => now()]);

        return response()->json(['updated' => $updated]);
    }

    /**
     * Remove one notification.
     */
    public function DeleteNotification(Notification $notification): JsonResponse
    {
        $notification->delete();

        return response()->json(status: 204);
    }
}

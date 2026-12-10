<?php

namespace Tests\Feature;

use App\Models\Notification;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class NotificationControllerTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private User $otherUser;

    protected function setUp(): void
    {
        parent::setUp();

        $this->user = User::factory()->create();
        $this->otherUser = User::factory()->create();
    }

    /**
     * Make one notification row for a user.
     */
    private function makeNotification(array $attributes = []): Notification
    {
        return Notification::create(array_merge([
            'user_id' => $this->user->id,
            'type' => Notification::TYPE_DUE_SOON,
            'message' => 'Order #1: "Clean Code" must be returned in 2 days.',
        ], $attributes));
    }

    /**
     * The list returns the notifications of one user only, newest first.
     */
    public function test_it_lists_the_notifications_of_one_user(): void
    {
        $this->makeNotification(['message' => 'First']);
        $this->makeNotification(['type' => Notification::TYPE_OVERDUE, 'message' => 'Second']);
        $this->makeNotification(['user_id' => $this->otherUser->id, 'message' => 'Not mine']);

        $this->getJson("/api/users/{$this->user->id}/notifications")
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.message', 'Second')
            ->assertJsonPath('data.0.type', Notification::TYPE_OVERDUE)
            ->assertJsonPath('data.0.is_read', false);
    }

    /**
     * The unread filter keeps the notifications without a read date.
     */
    public function test_it_lists_only_the_unread_notifications(): void
    {
        $this->makeNotification(['message' => 'Unread']);
        $this->makeNotification(['message' => 'Read', 'read_at' => now()]);

        $this->getJson("/api/users/{$this->user->id}/notifications?unread=1")
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.message', 'Unread');
    }

    /**
     * The list can filter by type.
     */
    public function test_it_filters_the_notifications_by_type(): void
    {
        $this->makeNotification();
        $this->makeNotification(['type' => Notification::TYPE_OVERDUE]);

        $this->getJson("/api/users/{$this->user->id}/notifications?type=overdue")
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.type', Notification::TYPE_OVERDUE);
    }

    /**
     * One notification is shown.
     */
    public function test_it_shows_one_notification(): void
    {
        $notification = $this->makeNotification();

        $this->getJson("/api/notifications/{$notification->id}")
            ->assertOk()
            ->assertJsonPath('data.id', $notification->id)
            ->assertJsonPath('data.message', $notification->message);
    }

    /**
     * Marking as read saves the date one time only.
     */
    public function test_it_marks_one_notification_as_read(): void
    {
        $notification = $this->makeNotification();

        $this->patchJson("/api/notifications/{$notification->id}/read")
            ->assertOk()
            ->assertJsonPath('data.is_read', true);

        $firstReadAt = $notification->fresh()->read_at;

        $this->patchJson("/api/notifications/{$notification->id}/read")
            ->assertOk()
            ->assertJsonPath('data.is_read', true);

        $this->assertNotNull($firstReadAt);
        $this->assertEquals($firstReadAt, $notification->fresh()->read_at);
    }

    /**
     * Read all touches the user notifications only.
     */
    public function test_it_marks_all_the_user_notifications_as_read(): void
    {
        $this->makeNotification();
        $this->makeNotification(['type' => Notification::TYPE_OVERDUE]);

        $other = Notification::create([
            'user_id' => $this->otherUser->id,
            'type' => Notification::TYPE_DUE_SOON,
            'message' => 'Keep me unread',
        ]);

        $this->patchJson("/api/users/{$this->user->id}/notifications/read-all")
            ->assertOk()
            ->assertJsonPath('updated', 2);

        $this->assertSame(0, $this->user->notifications()->unread()->count());
        $this->assertNull($other->fresh()->read_at);
    }

    /**
     * The unread count feeds the bell icon.
     */
    public function test_it_counts_the_unread_notifications(): void
    {
        $this->makeNotification();
        $this->makeNotification(['type' => Notification::TYPE_OVERDUE]);
        $this->makeNotification(['read_at' => now()]);

        $this->getJson("/api/users/{$this->user->id}/notifications/unread-count")
            ->assertOk()
            ->assertJsonPath('unread_count', 2);
    }

    /**
     * One notification can be deleted.
     */
    public function test_it_deletes_one_notification(): void
    {
        $notification = $this->makeNotification();

        $this->deleteJson("/api/notifications/{$notification->id}")->assertNoContent();

        $this->assertDatabaseMissing('notifications', ['id' => $notification->id]);
    }

    /**
     * A missing notification gives a 404.
     */
    public function test_it_returns_404_for_a_missing_notification(): void
    {
        $this->getJson('/api/notifications/999')->assertNotFound();
        $this->patchJson('/api/notifications/999/read')->assertNotFound();
    }
}

<?php

namespace Tests\Feature;

use App\Models\Order;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class UserControllerTest extends TestCase
{
    use RefreshDatabase;

    /**
     * The list endpoint returns users without the password.
     */
    public function test_it_lists_users(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());
        User::factory()->count(2)->create();

        $response = $this->getJson('/api/users');

        $response->assertOk()
            ->assertJsonCount(3, 'data')
            ->assertJsonMissingPath('data.0.password');
    }

    /**
     * The list endpoint filters by role.
     */
    public function test_it_filters_users_by_role(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());
        User::factory()->count(2)->create();

        $response = $this->getJson('/api/users?role=manager');

        $response->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.role', User::ROLE_MANAGER);
    }

    /**
     * A new borrower can be created and the password is hashed.
     */
    public function test_it_creates_a_user(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());

        $response = $this->postJson('/api/users', [
            'full_name' => 'Ali Ahmad',
            'phone' => '0912345678',
            'password' => 'secret123',
            'role' => User::ROLE_BORROWER,
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.full_name', 'Ali Ahmad')
            ->assertJsonPath('data.phone', '0912345678')
            ->assertJsonMissingPath('data.password');

        $user = User::where('phone', '0912345678')->firstOrFail();
        $this->assertNotSame('secret123', $user->password);
        $this->assertTrue(password_verify('secret123', $user->password));
    }

    /**
     * Invalid input is rejected and nothing is stored.
     */
    public function test_it_rejects_invalid_user_data(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());

        $response = $this->postJson('/api/users', [
            'full_name' => '',
            'phone' => '',
            'password' => '123',
            'role' => 'admin',
        ]);

        $response->assertUnprocessable()
            ->assertJsonValidationErrors(['full_name', 'phone', 'password', 'role']);

        // Only the acting manager exists.
        $this->assertDatabaseCount('users', 1);
    }

    /**
     * The phone number must be unique.
     */
    public function test_it_rejects_a_duplicate_phone(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());
        User::factory()->create(['phone' => '0911111111']);

        $response = $this->postJson('/api/users', [
            'full_name' => 'Sara',
            'phone' => '0911111111',
            'password' => 'secret123',
            'role' => User::ROLE_BORROWER,
        ]);

        $response->assertUnprocessable()->assertJsonValidationErrors(['phone']);
    }

    /**
     * A single user can be shown.
     */
    public function test_it_shows_a_user(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());
        $user = User::factory()->create();

        $response = $this->getJson("/api/users/{$user->id}");

        $response->assertOk()
            ->assertJsonPath('data.id', $user->id)
            ->assertJsonPath('data.phone', $user->phone);
    }

    /**
     * A user can be updated and the password is re-hashed.
     */
    public function test_it_updates_a_user(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());
        $user = User::factory()->create(['phone' => '0912222222']);

        $response = $this->putJson("/api/users/{$user->id}", [
            'full_name' => 'New Name',
            'phone' => '0913333333',
            'password' => 'newsecret1',
        ]);

        $response->assertOk()
            ->assertJsonPath('data.full_name', 'New Name')
            ->assertJsonPath('data.phone', '0913333333');

        $user->refresh();
        $this->assertTrue(password_verify('newsecret1', $user->password));
    }

    /**
     * A user can keep their own phone while updating other fields.
     */
    public function test_it_allows_the_same_phone_on_update(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());
        $user = User::factory()->create(['phone' => '0914444444']);

        $response = $this->putJson("/api/users/{$user->id}", [
            'full_name' => 'Same Phone',
            'phone' => '0914444444',
        ]);

        $response->assertOk()->assertJsonPath('data.full_name', 'Same Phone');
    }

    /**
     * A user with no orders can be deleted.
     */
    public function test_it_deletes_a_user(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());
        $user = User::factory()->create();

        $response = $this->deleteJson("/api/users/{$user->id}");

        $response->assertNoContent();
        $this->assertDatabaseMissing('users', ['id' => $user->id]);
    }

    /**
     * A user with orders is kept, because orders reference the user.
     */
    public function test_it_blocks_deleting_a_user_with_orders(): void
    {
        Sanctum::actingAs(User::factory()->manager()->create());
        $user = User::factory()->create();

        Order::forceCreate([
            'user_id' => $user->id,
            'status' => 'pending',
            'payment_status' => 'unpaid',
            'order_date' => now()->toDateString(),
            'total_amount' => 10,
        ]);

        $response = $this->deleteJson("/api/users/{$user->id}");

        $response->assertStatus(409);
        $this->assertDatabaseHas('users', ['id' => $user->id]);
    }
}

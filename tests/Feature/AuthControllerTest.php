<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AuthControllerTest extends TestCase
{
    use RefreshDatabase;

    public function test_registration_always_creates_a_borrower(): void
    {
        $this->postJson('/api/auth/register', [
            'full_name' => 'Test User',
            'phone' => '0912345678',
            'password' => 'secret123',
            'role' => User::ROLE_MANAGER,
        ])
            ->assertCreated()
            ->assertJsonPath('user.role', User::ROLE_BORROWER);

        $this->assertDatabaseHas('users', [
            'phone' => '0912345678',
            'role' => User::ROLE_BORROWER,
        ]);
    }
}

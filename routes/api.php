<?php

use App\Http\Controllers\UserController;
use Illuminate\Support\Facades\Route;

/*
| Users endpoints (borrower / manager).
| Written one by one so each endpoint is clear.
*/

// List users. Optional filters: ?role=manager, ?search=name-or-phone, ?page=1
Route::get('/users', [UserController::class, 'index'])->name('users.index');

// Create a user (borrower or manager).
Route::post('/users', [UserController::class, 'store'])->name('users.store');

// Show one user.
Route::get('/users/{user}', [UserController::class, 'show'])->name('users.show');

// Update one user. PUT replaces, PATCH changes part of the data.
Route::match(['put', 'patch'], '/users/{user}', [UserController::class, 'update'])->name('users.update');

// Delete one user. Returns 409 if the user has orders.
Route::delete('/users/{user}', [UserController::class, 'destroy'])->name('users.destroy');

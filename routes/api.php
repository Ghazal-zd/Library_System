<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\FavoriteController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\OrderController;
use App\Http\Controllers\Api\ReportController;
use App\Http\Controllers\BookController;
use App\Http\Controllers\BookTypeController;
use App\Http\Controllers\UserController;
use Illuminate\Support\Facades\Route;

Route::get('/health', fn () => response()->json(['status' => 'ok']));

/*
| Authentication.
*/
Route::post('/auth/register', [AuthController::class, 'register']);
Route::post('/auth/login', [AuthController::class, 'login']);

/*
| Public catalogue: book types and books.
| Written one by one so each endpoint is clear.
*/
Route::get('/book-types', [BookTypeController::class, 'ListOfBookTypes'])->name('book-types.list');
Route::get('/book-types/{book_type}', [BookTypeController::class, 'ShowBookType'])->name('book-types.show');

Route::get('/books', [BookController::class, 'ListOfBooks'])->name('books.list');
Route::get('/books/{book}', [BookController::class, 'ShowBook'])->name('books.show');

/*
| Authenticated endpoints shared by borrowers and managers.
*/
Route::middleware('auth:sanctum')->group(function () {
    Route::get('/auth/me', [AuthController::class, 'me']);
    Route::put('/auth/profile', [AuthController::class, 'updateProfile']);
    Route::post('/auth/logout', [AuthController::class, 'logout']);

    Route::get('/favorites', [FavoriteController::class, 'index']);
    Route::post('/favorites', [FavoriteController::class, 'store']);
    Route::delete('/favorites/{book}', [FavoriteController::class, 'destroy']);

    Route::get('/orders', [OrderController::class, 'index']);
    Route::post('/orders', [OrderController::class, 'store']);
    Route::get('/orders/{order}', [OrderController::class, 'show']);
    Route::patch('/orders/{order}/status', [OrderController::class, 'updateStatus']);

    Route::get('/notifications', [NotificationController::class, 'index']);
    Route::patch('/notifications/read-all', [NotificationController::class, 'markAllRead']);
    Route::patch('/notifications/{notification}/read', [NotificationController::class, 'markRead']);

    Route::get('/reports/me', [ReportController::class, 'me']);
});

/*
| Manager-only endpoints: catalogue management and user management.
*/
Route::middleware(['auth:sanctum', 'role:manager'])->group(function () {
    Route::post('/users', [UserController::class, 'CreateUser'])->name('users.create');
    Route::get('/users', [UserController::class, 'ListOfUsers'])->name('users.list');
    Route::get('/users/{user}', [UserController::class, 'ShowUser'])->name('users.show');
    Route::match(['put', 'patch'], '/users/{user}', [UserController::class, 'UpdateUser'])->name('users.update');
    Route::delete('/users/{user}', [UserController::class, 'DeleteUser'])->name('users.delete');

    Route::post('/book-types', [BookTypeController::class, 'CreateBookType'])->name('book-types.create');
    Route::match(['put', 'patch'], '/book-types/{book_type}', [BookTypeController::class, 'UpdateBookType'])->name('book-types.update');
    Route::delete('/book-types/{book_type}', [BookTypeController::class, 'DeleteBookType'])->name('book-types.delete');

    Route::post('/books', [BookController::class, 'AddNewBook'])->name('books.create');
    Route::match(['put', 'patch'], '/books/{book}', [BookController::class, 'UpdateBook'])->name('books.update');
    Route::delete('/books/{book}', [BookController::class, 'DeleteBook'])->name('books.delete');

    Route::patch('/orders/{order}/payment', [OrderController::class, 'updatePayment']);

    Route::get('/reports/summary', [ReportController::class, 'summary']);
});

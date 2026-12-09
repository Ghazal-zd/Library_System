<?php

use App\Http\Controllers\BookController;
use App\Http\Controllers\BookTypeController;
use App\Http\Controllers\UserController;
use Illuminate\Support\Facades\Route;

/*
| Users endpoints (borrower / manager).
| Written one by one so each endpoint is clear.
*/

// List users. Optional filters: ?role=manager, ?search=name-or-phone, ?page=1
Route::get('/users', [UserController::class, 'ListOfUsers'])->name('users.list');

// Create a user (borrower or manager).
Route::post('/users', [UserController::class, 'CreateUser'])->name('users.create');

// Show one user.
Route::get('/users/{user}', [UserController::class, 'ShowUser'])->name('users.show');

// Update one user. PUT replaces, PATCH changes part of the data.
Route::match(['put', 'patch'], '/users/{user}', [UserController::class, 'UpdateUser'])->name('users.update');

// Delete one user. Returns 409 if the user has orders.
Route::delete('/users/{user}', [UserController::class, 'DeleteUser'])->name('users.delete');

/*
| Book types (categories) endpoints.
*/

// List book types. Optional filter: ?search=name
Route::get('/book-types', [BookTypeController::class, 'ListOfBookTypes'])->name('book-types.list');

// Create a book type.
Route::post('/book-types', [BookTypeController::class, 'CreateBookType'])->name('book-types.create');

// Show one book type.
Route::get('/book-types/{book_type}', [BookTypeController::class, 'ShowBookType'])->name('book-types.show');

// Update one book type.
Route::match(['put', 'patch'], '/book-types/{book_type}', [BookTypeController::class, 'UpdateBookType'])->name('book-types.update');

// Delete one book type. Returns 409 if the type still has books.
Route::delete('/book-types/{book_type}', [BookTypeController::class, 'DeleteBookType'])->name('book-types.delete');

/*
| Books endpoints.
*/

// List books. Optional filters: ?search=title-author-category, ?book_type_id=1, ?available=1, ?page=1
Route::get('/books', [BookController::class, 'ListOfBooks'])->name('books.list');

// Create a book (manager).
Route::post('/books', [BookController::class, 'AddNewBook'])->name('books.create');

// Show the details of one book.
Route::get('/books/{book}', [BookController::class, 'ShowBook'])->name('books.show');

// Update one book.
Route::match(['put', 'patch'], '/books/{book}', [BookController::class, 'UpdateBook'])->name('books.update');

// Delete one book. Returns 409 if the book is used in orders.
Route::delete('/books/{book}', [BookController::class, 'DeleteBook'])->name('books.delete');

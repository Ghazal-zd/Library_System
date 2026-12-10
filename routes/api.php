<?php

use App\Http\Controllers\BookController;
use App\Http\Controllers\BookTypeController;
use App\Http\Controllers\NotificationController;
use App\Http\Controllers\OrderController;
use App\Http\Controllers\OrderItemController;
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

/*
| Borrow orders endpoints.
*/

// List orders. Optional filters: ?status=, ?payment_status=, ?user_id=, ?search=name-or-phone, ?overdue=1, ?from=, ?to=, ?page=1
Route::get('/orders', [OrderController::class, 'ListOfOrders'])->name('orders.list');

// Create an order with its books. The totals are calculated on the server.
Route::post('/orders', [OrderController::class, 'CreateOrder'])->name('orders.create');

// Show one order with its user and its books.
Route::get('/orders/{order}', [OrderController::class, 'ShowOrder'])->name('orders.show');

// Update the order date or the payment status.
Route::match(['put', 'patch'], '/orders/{order}', [OrderController::class, 'UpdateOrder'])->name('orders.update');

// Change the status: pending -> approved -> active -> completed (or rejected).
Route::patch('/orders/{order}/status', [OrderController::class, 'ChangeOrderStatus'])->name('orders.status');

// Delete an order that never started. Returns 409 when it is active or completed.
Route::delete('/orders/{order}', [OrderController::class, 'DeleteOrder'])->name('orders.delete');

/*
| Order items endpoints (the books inside an order).
*/

// List the books of one order.
Route::get('/orders/{order}/items', [OrderItemController::class, 'ListOfOrderItems'])->name('orders.items.list');

// Add a book to an order.
Route::post('/orders/{order}/items', [OrderItemController::class, 'AddNewOrderItem'])->name('orders.items.create');

// Change one book of an order (quantity or dates).
Route::match(['put', 'patch'], '/orders/{order}/items/{item}', [OrderItemController::class, 'UpdateOrderItem'])->name('orders.items.update');

// Remove one book from an order.
Route::delete('/orders/{order}/items/{item}', [OrderItemController::class, 'DeleteOrderItem'])->name('orders.items.delete');

/*
| Notifications endpoints (in-app only, no mail or push).
| The client polls the list and shows the unread count on a bell icon.
*/

// List the notifications of one user. Optional filters: ?unread=1, ?type=, ?per_page=15
Route::get('/users/{user}/notifications', [NotificationController::class, 'ListOfUserNotifications'])->name('users.notifications.list');

// Unread count for the bell icon.
Route::get('/users/{user}/notifications/unread-count', [NotificationController::class, 'CountOfUnreadUserNotifications'])->name('users.notifications.unread_count');

// Show one notification.
Route::get('/notifications/{notification}', [NotificationController::class, 'ShowNotification'])->name('notifications.show');

// Mark one notification as read.
Route::patch('/notifications/{notification}/read', [NotificationController::class, 'MarkNotificationAsRead'])->name('notifications.read');

// Mark every unread notification of one user as read.
Route::patch('/users/{user}/notifications/read-all', [NotificationController::class, 'MarkAllUserNotificationsAsRead'])->name('users.notifications.read_all');

// Delete one notification.
Route::delete('/notifications/{notification}', [NotificationController::class, 'DeleteNotification'])->name('notifications.delete');

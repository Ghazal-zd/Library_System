<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Book;
use App\Models\Favorite;
use App\Models\Order;
use App\Models\OrderItem;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

class ReportController extends Controller
{
    public function managerSummary(Request $request): JsonResponse
    {
        [$from, $to] = $this->resolveDateRange($request);

        $ordersInRange = Order::query()
            ->whereDate('order_date', '>=', $from)
            ->whereDate('order_date', '<=', $to);

        $ordersByStatus = (clone $ordersInRange)
            ->selectRaw('status, count(*) as total')
            ->groupBy('status')
            ->pluck('total', 'status')
            ->map(fn ($total) => (int) $total);

        $borrowedBooks = OrderItem::query()
            ->whereHas('order', function ($query) use ($from, $to) {
                $query->whereDate('order_date', '>=', $from)
                    ->whereDate('order_date', '<=', $to)
                    ->whereIn('status', [Order::STATUS_APPROVED, Order::STATUS_ACTIVE, Order::STATUS_COMPLETED]);
            })
            ->sum('quantity');

        $activeLoans = OrderItem::query()
            ->whereHas('order', fn ($query) => $query->where('status', Order::STATUS_ACTIVE))
            ->sum('quantity');

        $overdueItems = OrderItem::query()
            ->whereHas('order', fn ($query) => $query->where('status', Order::STATUS_ACTIVE))
            ->whereDate('due_date', '<', Carbon::today())
            ->count();

        $revenue = (clone $ordersInRange)
            ->where('payment_status', Order::PAYMENT_PAID)
            ->where('status', '!=', Order::STATUS_REJECTED)
            ->sum('total_amount');

        $topBooks = DB::table('order_items')
            ->join('orders', 'orders.id', '=', 'order_items.order_id')
            ->join('books', 'books.id', '=', 'order_items.book_id')
            ->whereDate('orders.order_date', '>=', $from)
            ->whereDate('orders.order_date', '<=', $to)
            ->whereIn('orders.status', [Order::STATUS_APPROVED, Order::STATUS_ACTIVE, Order::STATUS_COMPLETED])
            ->groupBy('books.id', 'books.title', 'books.author')
            ->orderByDesc('times_borrowed')
            ->limit(5)
            ->get([
                'books.id',
                'books.title',
                'books.author',
                DB::raw('sum(order_items.quantity) as times_borrowed'),
            ])
            ->map(fn ($row) => [
                'id' => (int) $row->id,
                'title' => $row->title,
                'author' => $row->author,
                'times_borrowed' => (int) $row->times_borrowed,
            ]);

        $series = (clone $ordersInRange)
            ->selectRaw('order_date as date, count(*) as orders, sum(total_amount) as revenue')
            ->groupBy('order_date')
            ->orderBy('order_date')
            ->get()
            ->map(fn ($row) => [
                'date' => (string) $row->date,
                'orders' => (int) $row->orders,
                'revenue' => (float) $row->revenue,
            ]);

        return response()->json([
            'data' => [
                'range' => ['from' => $from, 'to' => $to],
                'totals' => [
                    'orders' => (clone $ordersInRange)->count(),
                    'borrowed_books' => (int) $borrowedBooks,
                    'active_loans' => (int) $activeLoans,
                    'overdue_items' => (int) $overdueItems,
                    'revenue' => (float) $revenue,
                    'unpaid_orders' => (clone $ordersInRange)->where('payment_status', Order::PAYMENT_UNPAID)->count(),
                ],
                'orders_by_status' => $ordersByStatus,
                'books' => [
                    'titles' => Book::count(),
                    'copies_available' => (int) Book::sum('quantity'),
                    'low_stock' => Book::query()
                        ->where('quantity', '<=', 2)
                        ->orderBy('quantity')
                        ->limit(5)
                        ->get(['id', 'title', 'author', 'quantity']),
                ],
                'top_books' => $topBooks,
                'series' => $series,
                'generated_at' => now()->toIso8601String(),
            ],
        ]);
    }

    public function borrowerSummary(Request $request): JsonResponse
    {
        [$from, $to] = $this->resolveDateRange($request);
        $user = $request->user();

        $ordersInRange = Order::query()
            ->where('user_id', $user->id)
            ->whereDate('order_date', '>=', $from)
            ->whereDate('order_date', '<=', $to);

        $borrowedBooks = OrderItem::query()
            ->whereHas('order', function ($query) use ($user, $from, $to) {
                $query->where('user_id', $user->id)
                    ->whereDate('order_date', '>=', $from)
                    ->whereDate('order_date', '<=', $to)
                    ->whereIn('status', [Order::STATUS_APPROVED, Order::STATUS_ACTIVE, Order::STATUS_COMPLETED]);
            })
            ->sum('quantity');

        $activeLoans = OrderItem::query()
            ->whereHas('order', fn ($query) => $query
                ->where('user_id', $user->id)
                ->where('status', Order::STATUS_ACTIVE))
            ->sum('quantity');

        $overdueItems = OrderItem::query()
            ->whereHas('order', fn ($query) => $query
                ->where('user_id', $user->id)
                ->where('status', Order::STATUS_ACTIVE))
            ->whereDate('due_date', '<', Carbon::today())
            ->count();

        $spent = (clone $ordersInRange)
            ->where('payment_status', Order::PAYMENT_PAID)
            ->where('status', '!=', Order::STATUS_REJECTED)
            ->sum('total_amount');

        $series = (clone $ordersInRange)
            ->selectRaw('order_date as date, count(*) as orders, sum(total_amount) as revenue')
            ->groupBy('order_date')
            ->orderBy('order_date')
            ->get()
            ->map(fn ($row) => [
                'date' => (string) $row->date,
                'orders' => (int) $row->orders,
                'revenue' => (float) $row->revenue,
            ]);

        return response()->json([
            'data' => [
                'range' => ['from' => $from, 'to' => $to],
                'totals' => [
                    'orders' => (clone $ordersInRange)->count(),
                    'borrowed_books' => (int) $borrowedBooks,
                    'active_loans' => (int) $activeLoans,
                    'overdue_items' => (int) $overdueItems,
                    'total_spent' => (float) $spent,
                    'favorites' => Favorite::where('user_id', $user->id)->count(),
                ],
                'series' => $series,
                'generated_at' => now()->toIso8601String(),
            ],
        ]);
    }

    /**
     * @return array{0: string, 1: string}
     */
    private function resolveDateRange(Request $request): array
    {
        $data = $request->validate([
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date', 'after_or_equal:from'],
        ]);

        $to = isset($data['to']) ? Carbon::parse($data['to']) : Carbon::today();
        $from = isset($data['from']) ? Carbon::parse($data['from']) : (clone $to)->subDays(29);

        return [$from->toDateString(), $to->toDateString()];
    }
}

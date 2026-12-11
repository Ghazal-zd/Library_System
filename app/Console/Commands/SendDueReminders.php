<?php

namespace App\Console\Commands;

use App\Models\Notification;
use App\Models\OrderItem;
use Illuminate\Console\Command;
use Illuminate\Support\Carbon;

class SendDueReminders extends Command
{
    protected $signature = 'library:due-reminders {--days=2 : Notify when the due date is within this many days}';

    protected $description = 'Create return reminders for borrowers whose books are almost due';

    public function handle(): int
    {
        $days = max(0, (int) $this->option('days'));
        $today = Carbon::today();

        $items = OrderItem::query()
            ->with(['book', 'order'])
            ->whereHas('order', fn ($query) => $query->where('status', 'active'))
            ->whereNull('actual_return_date')
            ->whereDate('due_date', '>=', $today)
            ->whereDate('due_date', '<=', (clone $today)->addDays($days))
            ->get();

        $created = 0;

        foreach ($items as $item) {
            $alreadyNotified = Notification::query()
                ->where('user_id', $item->order->user_id)
                ->where('order_item_id', $item->id)
                ->where('type', 'due_soon')
                ->exists();

            if ($alreadyNotified) {
                continue;
            }

            $remaining = (int) $today->diffInDays(Carbon::parse($item->due_date));

            Notification::create([
                'user_id' => $item->order->user_id,
                'order_id' => $item->order_id,
                'order_item_id' => $item->id,
                'message' => sprintf(
                    'Return reminder: "%s" is due on %s (%d day(s) left).',
                    $item->book?->title ?? 'Book',
                    $item->due_date?->toDateString(),
                    $remaining
                ),
                'type' => 'due_soon',
                'data' => [
                    'order_id' => $item->order_id,
                    'book_title' => $item->book?->title,
                    'due_date' => $item->due_date?->toDateString(),
                    'days_remaining' => $remaining,
                ],
            ]);

            $created++;
        }

        $this->info("Created {$created} due reminder(s).");

        return self::SUCCESS;
    }
}

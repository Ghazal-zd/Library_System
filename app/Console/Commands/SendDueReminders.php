<?php

namespace App\Console\Commands;

use App\Services\NotificationService;
use Illuminate\Console\Command;

class SendDueReminders extends Command
{
    protected $signature = 'library:due-reminders {--days=2 : Notify when the due date is within this many days}';

    protected $description = 'Create in-app reminders for soon, today and late book returns';

    public function handle(NotificationService $notificationService): int
    {
        $days = max(0, (int) $this->option('days'));
        $created = $notificationService->sendDueDateReminders($days);

        $this->info("Created {$created} due reminder(s).");

        return self::SUCCESS;
    }
}

<?php

namespace App\Console\Commands;

use App\Services\NotificationService;
use Illuminate\Console\Command;

/**
 * Daily job that warns the borrower before, on and after the return date.
 */
class SendDueDateNotifications extends Command
{
    /**
     * The name used by the scheduler and by the terminal.
     */
    protected $signature = 'notifications:due';

    protected $description = 'Create in-app notifications for soon, today and late book returns.';

    public function handle(NotificationService $notificationService): int
    {
        $count = $notificationService->sendDueDateReminders();

        $this->info("Created {$count} due date notification(s).");

        return self::SUCCESS;
    }
}

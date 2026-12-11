<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

/*
| Every morning, warn the borrowers about near, today and late returns.
*/
Schedule::command('library:due-reminders')->dailyAt('08:00');

<?php

use Illuminate\Support\Facades\Schedule;

Schedule::command('library:due-reminders')->dailyAt('08:00');

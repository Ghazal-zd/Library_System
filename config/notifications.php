<?php

return [

    /*
    | Number of days before the due date when the borrower gets the first
    | reminder. The second reminder comes on the due date, and the third
    | one when the date passed.
    */
    'due_soon_days' => env('NOTIFICATIONS_DUE_SOON_DAYS', 2),

];

<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Add the notification type and the indexes the list and the
     * due date command need.
     */
    public function up(): void
    {
        Schema::table('notifications', function (Blueprint $table) {
            // type tells the client what the message is about.
            $table->string('type', 50)->default('general');

            // Fast read of one user notifications and unread count.
            $table->index(['user_id', 'read_at']);

            // Fast check that a reminder was already sent for an item.
            $table->index(['order_item_id', 'type']);
        });
    }

    public function down(): void
    {
        Schema::table('notifications', function (Blueprint $table) {
            $table->dropIndex(['user_id', 'read_at']);
            $table->dropIndex(['order_item_id', 'type']);
            $table->dropColumn('type');
        });
    }
};

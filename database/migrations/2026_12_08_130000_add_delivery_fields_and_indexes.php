<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('orders', function (Blueprint $table) {
            $table->string('delivery_address')->nullable()->after('total_amount');
            $table->string('delivery_phone')->nullable()->after('delivery_address');
            $table->enum('payment_method', ['cash', 'card', 'transfer'])
                ->default('cash')
                ->after('payment_status');

            $table->index(['status', 'order_date']);
        });

        Schema::table('order_items', function (Blueprint $table) {
            $table->index('due_date');
            $table->index('actual_return_date');
        });

        Schema::table('notifications', function (Blueprint $table) {
            $table->string('type')->default('general')->after('message');
            $table->json('data')->nullable()->after('type');
            $table->index(['user_id', 'read_at']);
        });
    }

    public function down(): void
    {
        Schema::table('orders', function (Blueprint $table) {
            $table->dropIndex(['status', 'order_date']);
            $table->dropColumn(['delivery_address', 'delivery_phone', 'payment_method']);
        });

        Schema::table('order_items', function (Blueprint $table) {
            $table->dropIndex(['due_date']);
            $table->dropIndex(['actual_return_date']);
        });

        Schema::table('notifications', function (Blueprint $table) {
            $table->dropIndex(['user_id', 'read_at']);
            $table->dropColumn(['type', 'data']);
        });
    }
};

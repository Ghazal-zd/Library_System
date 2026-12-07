<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('orders', function (Blueprint $table) {
            $table->id();
    
            $table->foreignId('user_id')
                  ->constrained('users')
                  ->restrictOnDelete();
    
            $table->enum('status', [
                'pending',
                'approved',
                'rejected',
                'active',
                'completed'
            ])->default('pending');

            $table->enum('payment_status', [
                'paid',
                'unpaid'
            ])->default('unpaid');
            $table->date('order_date');
            $table->decimal('total_amount', 10, 2);
            $table->timestamps();
        });

    }
    
    public function down(): void
    {
        Schema::dropIfExists('orders');
    }
};

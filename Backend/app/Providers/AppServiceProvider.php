<?php

namespace App\Providers;

use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        // Resource tunggal dikembalikan apa adanya agar kontrak JSON konsisten
        // dengan aplikasi Flutter dan panel admin. Collection berpaginasi
        // tetap memakai pembungkus `data` + `meta` bawaan Laravel.
        JsonResource::withoutWrapping();
    }
}

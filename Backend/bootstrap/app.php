<?php

use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        api: __DIR__.'/../routes/api.php',
        apiPrefix: 'api',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->alias([
            'admin' => \App\Http\Middleware\EnsureAdminRole::class,
        ]);

        // Aplikasi ini API-only (tidak ada route web/login). Jangan
        // me-redirect tamu ke route yang tidak ada; biarkan middleware
        // autentikasi melempar 401 JSON.
        $middleware->redirectGuestsTo(fn () => null);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        // Endpoint API selalu mengembalikan JSON, termasuk untuk error
        // validasi (422), autentikasi (401), dan otorisasi (403). Tanpa ini
        // request multipart tanpa header Accept akan di-redirect (302).
        $exceptions->shouldRenderJsonWhen(
            fn ($request) => $request->is('api/*') || $request->expectsJson(),
        );
    })
    ->create();

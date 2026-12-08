<?php

namespace Tests;

use Illuminate\Foundation\Testing\TestCase as BaseTestCase;

abstract class TestCase extends BaseTestCase
{
    /**
     * Ganti token Bearer dan buang guard yang masih menyimpan user dari
     * request sebelumnya. RequestGuard pada Laravel 11 menyimpan user di
     * memori selama satu proses test, sehingga tanpa ini request kedua
     * dengan token admin masih terbaca sebagai customer.
     */
    public function withToken($token, $type = 'Bearer')
    {
        if ($this->app->bound('auth')) {
            $this->app->make('auth')->forgetGuards();
        }

        return parent::withToken($token, $type);
    }
}

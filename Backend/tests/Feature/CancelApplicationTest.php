<?php

namespace Tests\Feature;

use App\Models\PawnApplication;
use Database\Seeders\AdminSeeder;
use Database\Seeders\CategorySeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CancelApplicationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed([CategorySeeder::class, AdminSeeder::class]);
    }

    private function registerCustomer(string $suffix = '1'): string
    {
        return $this->postJson('/api/register', [
            'name' => 'Nasabah '.$suffix,
            'phone' => '08123456789'.$suffix,
            'email' => 'nasabah'.$suffix.'@gadaikan.test',
            'password' => 'demo1234',
            'password_confirmation' => 'demo1234',
        ])->assertCreated()->json('token');
    }

    /** @return array<string, mixed> */
    private function submitApplication(string $token): array
    {
        return $this->withToken($token)
            ->postJson('/api/pawn-applications', [
                'category' => 'emas',
                'item_title' => 'Cincin Emas 10 Gram',
                'item_details' => [
                    'Kadar' => '22 Karat',
                    'Berat' => '10 gram',
                ],
                'estimated_value' => 8000000,
                'preferred_tenor_days' => 30,
            ])
            ->assertCreated()
            ->json();
    }

    public function test_nasabah_dapat_membatalkan_pengajuan_yang_masih_diproses(): void
    {
        $token = $this->registerCustomer();
        $application = $this->submitApplication($token);

        $this->withToken($token)
            ->postJson("/api/pawn-applications/{$application['id']}/cancel", [
                'reason' => 'Barang tidak jadi digadaikan.',
            ])
            ->assertOk()
            ->assertJsonPath('status', 'cancelled')
            ->assertJsonFragment(['title' => 'Dibatalkan'])
            ->assertJsonFragment(['note' => 'Barang tidak jadi digadaikan.']);

        $this->assertDatabaseHas('pawn_applications', [
            'id' => $application['id'],
            'status' => 'cancelled',
        ]);

        $this->withToken($token)
            ->getJson("/api/pawn-applications/{$application['id']}")
            ->assertOk()
            ->assertJsonPath('status', 'cancelled');
    }

    public function test_pengajuan_yang_sudah_diputuskan_tidak_dapat_dibatalkan(): void
    {
        $token = $this->registerCustomer();
        $application = $this->submitApplication($token);

        PawnApplication::whereKey($application['id'])
            ->update(['status' => 'offer_accepted']);

        $this->withToken($token)
            ->postJson("/api/pawn-applications/{$application['id']}/cancel")
            ->assertStatus(422);

        $this->assertDatabaseHas('pawn_applications', [
            'id' => $application['id'],
            'status' => 'offer_accepted',
        ]);
    }

    public function test_nasabah_lain_tidak_dapat_membatalkan_pengajuan(): void
    {
        $owner = $this->registerCustomer('1');
        $other = $this->registerCustomer('2');
        $application = $this->submitApplication($owner);

        $this->withToken($other)
            ->postJson("/api/pawn-applications/{$application['id']}/cancel")
            ->assertNotFound();
    }

    public function test_filter_dibatalkan_hanya_menampilkan_pengajuan_batal(): void
    {
        $token = $this->registerCustomer();
        $cancelled = $this->submitApplication($token);
        $active = $this->submitApplication($token);

        $this->withToken($token)
            ->postJson("/api/pawn-applications/{$cancelled['id']}/cancel")
            ->assertOk();

        $filtered = $this->withToken($token)
            ->getJson('/api/pawn-applications?status=cancelled')
            ->assertOk()
            ->json('data');

        $this->assertCount(1, $filtered);
        $this->assertSame($cancelled['code'], $filtered[0]['code']);
        $this->assertSame('cancelled', $filtered[0]['status']);

        $this->withToken($token)
            ->getJson('/api/pawn-applications?status=submitted')
            ->assertOk()
            ->assertJsonFragment(['code' => $active['code']])
            ->assertJsonMissing(['code' => $cancelled['code']]);
    }
}

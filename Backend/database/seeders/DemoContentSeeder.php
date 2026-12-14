<?php

namespace Database\Seeders;

use App\Models\Faq;
use App\Models\Outlet;
use App\Models\Promotion;
use App\Models\SimulationConfig;
use Illuminate\Database\Seeder;

class DemoContentSeeder extends Seeder
{
    public function run(): void
    {
        SimulationConfig::updateOrCreate(['id' => 1], [
            'plafon_percentage_by_category' => [
                'elektronik' => 0.70,
                'emas' => 0.85,
                'bpkb' => 0.75,
            ],
            'fee_rate_per_period' => 0.015,
            'period_days' => 15,
            'allowed_tenor_days' => [15, 30, 60, 90],
            'min_estimated_value' => 300000,
            'max_estimated_value' => 100000000,
            'disclaimer' => 'Hasil simulasi, bukan penawaran final. Tarif dan plafon akhir ditentukan setelah pemeriksaan fisik dan dokumen.',
            'is_demo' => true,
        ]);

        Outlet::updateOrCreate(['id' => 1], [
            'name' => 'Gadaikan Cabang Jambi',
            'address' => 'Jl. H. Adam Malik No. 88, Kota Jambi',
            'city' => 'Jambi',
            'hours' => 'Senin - Jumat, 09.00 - 16.00 WIB',
            'phone' => '08117456322',
            'latitude' => null,
            'longitude' => null,
            'is_demo' => true,
        ]);

        Promotion::updateOrCreate(['title' => 'Promo Desember: Hadiah Emas 10 Gram'], [
            'period' => '1 - 31 Desember 2026',
            'summary' => 'Ajukan gadai di Gadaikan Cabang Jambi selama Desember 2026 dan dapatkan hadiah emas 10 gram untuk pengajuan terpilih.',
            'terms' => 'Berlaku 1 - 31 Desember 2026. Minimal nilai pinjaman Rp5.000.000 dan pengajuan disetujui. Hadiah diberikan setelah akad selesai. Syarat dan ketentuan berlaku.',
            'badge_text' => 'Promo Desember',
            'is_demo' => true,
        ]);

        $faqs = [
            [
                'category' => 'Umum',
                'question' => 'Apakah data di aplikasi ini nyata?',
                'answer' => 'Data yang ditampilkan merupakan data simulasi untuk keperluan pengujian dan pengembangan aplikasi. Tidak terdapat transaksi gadai atau pembayaran uang sungguhan.',
            ],
            [
                'category' => 'Umum',
                'question' => 'Apa itu aplikasi Gadaikan?',
                'answer' => 'Gadaikan merupakan platform digital yang dirancang untuk memudahkan pengguna dalam melakukan pengajuan gadai barang secara online melalui perangkat mobile.',
            ],
            [
                'category' => 'Pengajuan Gadai',
                'question' => 'Barang apa saja yang bisa digadaikan?',
                'answer' => 'Gadaikan menyediakan kategori pengajuan untuk barang elektronik, emas, dan BPKB kendaraan.',
            ],
            [
                'category' => 'Pengajuan Gadai',
                'question' => 'Bagaimana cara mengajukan gadai?',
                'answer' => 'Pilih kategori barang, lengkapi informasi barang, unggah foto atau dokumen yang diperlukan, kemudian kirim pengajuan melalui aplikasi.',
            ],
            [
                'category' => 'Pengajuan Gadai',
                'question' => 'Apakah pengajuan gadai bisa dilakukan secara online?',
                'answer' => 'Pengguna dapat mengisi dan mengirimkan data pengajuan melalui aplikasi tanpa harus mengisi formulir secara manual.',
            ],
            [
                'category' => 'Status Pengajuan',
                'question' => 'Bagaimana cara mengetahui status pengajuan?',
                'answer' => 'Pengguna dapat memantau perkembangan pengajuan melalui menu Pengajuan.',
            ],
            [
                'category' => 'Status Pengajuan',
                'question' => 'Apa yang terjadi jika pengajuan ditolak?',
                'answer' => 'Status pengajuan akan menampilkan hasil pemeriksaan. Pengguna dapat melihat kembali informasi pengajuannya.',
            ],
            [
                'category' => 'Akun dan Profil',
                'question' => 'Bagaimana cara mengubah data profil?',
                'answer' => 'Buka menu Profil, pilih Ubah Data Profil, kemudian sesuaikan informasi yang ingin diperbarui.',
            ],
            [
                'category' => 'Akun dan Profil',
                'question' => 'Apakah saya bisa mengganti nomor telepon?',
                'answer' => 'Pengguna dapat memperbarui informasi profil melalui menu pengaturan profil apabila fitur tersebut tersedia.',
            ],
            [
                'category' => 'Keamanan dan Privasi',
                'question' => 'Apakah data pribadi saya aman?',
                'answer' => 'Aplikasi Gadaikan dirancang dengan memperhatikan keamanan informasi pengguna. Namun, pada versi prototipe ini, fitur keamanan dan pengelolaan data masih dalam tahap pengembangan.',
            ],
        ];

        foreach ($faqs as $faq) {
            Faq::updateOrCreate(
                ['question' => $faq['question']],
                [
                    'answer' => $faq['answer'],
                    'category' => $faq['category'],
                    'is_demo' => true,
                ],
            );
        }
    }
}

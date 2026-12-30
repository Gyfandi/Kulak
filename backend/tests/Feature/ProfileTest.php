<?php

namespace Tests\Feature;

use App\Models\Item;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use PHPOpenSourceSaver\JWTAuth\Facades\JWTAuth;
use Tests\TestCase;

class ProfileTest extends TestCase
{
    use RefreshDatabase;

    private function actingWithToken(User $user): static
    {
        return $this->withToken(JWTAuth::fromUser($user));
    }

    public function test_me_menyertakan_tanggal_bergabung(): void
    {
        $user = User::factory()->create();

        $this->actingWithToken($user)->getJson('/api/me')
            ->assertOk()
            ->assertJsonPath('created_at', $user->created_at->toIso8601String());
    }

    public function test_ganti_password(): void
    {
        $user = User::factory()->create(['password' => 'lama12345']);

        $this->actingWithToken($user)->putJson('/api/me/password', [
            'current_password' => 'lama12345',
            'password' => 'baru12345',
            'password_confirmation' => 'baru12345',
        ])->assertOk();

        $this->assertTrue(Hash::check('baru12345', $user->fresh()->password));
    }

    public function test_password_lama_salah_ditolak(): void
    {
        $user = User::factory()->create(['password' => 'lama12345']);

        $this->actingWithToken($user)->putJson('/api/me/password', [
            'current_password' => 'salah1234',
            'password' => 'baru12345',
            'password_confirmation' => 'baru12345',
        ])->assertStatus(422)->assertJsonValidationErrors('current_password');

        $this->assertTrue(Hash::check('lama12345', $user->fresh()->password));
    }

    public function test_password_tanpa_angka_ditolak(): void
    {
        $user = User::factory()->create(['password' => 'lama12345']);

        $this->actingWithToken($user)->putJson('/api/me/password', [
            'current_password' => 'lama12345',
            'password' => 'hurufsaja',
            'password_confirmation' => 'hurufsaja',
        ])->assertStatus(422)->assertJsonValidationErrors('password');
    }

    public function test_upload_foto_profil_mengganti_foto_lama(): void
    {
        Storage::fake('public');
        $user = User::factory()->create();
        $png = base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');
        $upload = fn () => $this->actingWithToken($user->fresh())->post(
            '/api/me/avatar',
            ['avatar' => UploadedFile::fake()->createWithContent('foto.png', $png)],
            ['Accept' => 'application/json'],
        )->assertOk();

        $upload();
        $first = Storage::disk('public')->allFiles('avatars');
        $upload();
        $second = Storage::disk('public')->allFiles('avatars');

        $this->assertCount(1, $second);
        $this->assertNotSame($first, $second);
        $this->assertStringContainsString($second[0], $user->fresh()->avatar_url);
    }

    public function test_detail_barang_menyertakan_foto_penjual(): void
    {
        $user = User::factory()->create(['avatar_url' => 'http://localhost/storage/avatars/a.jpg']);
        $item = Item::create([
            'user_id' => $user->id,
            'name' => 'Sepeda',
            'price' => 1000,
            'description' => '',
            'location' => 'Malang',
            'status' => 'active',
        ]);

        $this->getJson('/api/items/'.$item->id)
            ->assertOk()
            ->assertJsonPath('seller_avatar_url', $user->avatar_url);
    }
}

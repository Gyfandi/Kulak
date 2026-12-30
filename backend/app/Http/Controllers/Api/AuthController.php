<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rules\Password;
use Illuminate\Validation\Rule;
use PHPOpenSourceSaver\JWTAuth\Facades\JWTAuth;
use PHPOpenSourceSaver\JWTAuth\Exceptions\JWTException;

class AuthController extends Controller
{
    /**
     * Register akun baru.
     */
    public function register(Request $request)
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'max:255', 'unique:users,email'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
        ]);

        $user = User::create([
            'name' => $validated['name'],
            'email' => $validated['email'],
            'password' => $validated['password'],
        ]);

        $token = JWTAuth::fromUser($user);

        return $this->respondWithToken($token, 201);
    }

    /**
     * Login menggunakan email dan password.
     */
    public function login(Request $request)
    {
        $credentials = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        if (! $token = JWTAuth::attempt($credentials)) {
            return response()->json([
                'message' => 'Email atau kata sandi salah',
            ], 401);
        }

        return $this->respondWithToken($token);
    }

    /**
     * Refresh token.
     */
    public function refresh()
    {
        try {
            $token = JWTAuth::parseToken()->refresh();

            return $this->respondWithToken($token);
        } catch (JWTException $exception) {
            return response()->json([
                'message' => 'Token tidak valid atau masa refresh telah berakhir',
            ], 401);
        }
    }

    /**
     * Logout dan blacklist token.
     */
    public function logout()
    {
        JWTAuth::invalidate(JWTAuth::getToken());

        return response()->json([
            'message' => 'Berhasil logout',
        ]);
    }

    /**
     * Mendapatkan informasi profil pengguna.
     */
    public function me()
    {
        $user = JWTAuth::parseToken()->authenticate();

        return response()->json($this->userPayload($user));
    }

    /**
     * Memperbarui profil pengguna.
     */
    public function updateMe(Request $request)
    {
        $user = JWTAuth::parseToken()->authenticate();

        $validated = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'max:255'],
            'email' => [
                'sometimes',
                'required',
                'email',
                'max:255',
                Rule::unique('users', 'email')->ignore($user->id),
            ],
            'phone' => ['sometimes', 'nullable', 'string', 'max:20'],
        ]);

        $user->update($validated);

        return response()->json([
            'message' => 'Profil berhasil diperbarui',
            'user' => $this->userPayload($user),
        ]);
    }

    /**
     * Mengganti password pengguna.
     */
    public function updatePassword(Request $request)
    {
        $user = JWTAuth::parseToken()->authenticate();

        $validated = $request->validate([
            'current_password' => ['required', 'string'],
            'password' => ['required', 'string', 'confirmed', 'different:current_password', Password::min(8)->letters()->numbers()],
        ]);

        // 422 (bukan 401) supaya aplikasi tidak menganggap sesi berakhir.
        if (! Hash::check($validated['current_password'], $user->password)) {
            return response()->json([
                'message' => 'Password lama salah',
                'errors' => ['current_password' => ['Password lama salah']],
            ], 422);
        }

        $user->update(['password' => $validated['password']]);

        return response()->json(['message' => 'Password berhasil diubah']);
    }

    /**
     * Mengganti foto profil pengguna.
     */
    public function updateAvatar(Request $request)
    {
        $user = JWTAuth::parseToken()->authenticate();

        $request->validate([
            'avatar' => ['required', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
        ]);

        $oldUrl = $user->avatar_url;
        $path = $request->file('avatar')->store('avatars', 'public');

        $user->update(['avatar_url' => url(Storage::url($path))]);

        if ($oldUrl) {
            $oldPath = str_replace('/storage/', '', parse_url($oldUrl, PHP_URL_PATH));
            Storage::disk('public')->delete($oldPath);
        }

        return response()->json([
            'message' => 'Foto profil berhasil diperbarui',
            'user' => $this->userPayload($user),
        ]);
    }

    private function userPayload(User $user): array
    {
        return [
            'id' => $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'phone' => $user->phone,
            'avatar_url' => $user->avatar_url,
            'created_at' => $user->created_at?->toIso8601String(),
        ];
    }

    /**
     * Format response token.
     */
    protected function respondWithToken(string $token, int $status = 200)
    {
        $user = JWTAuth::setToken($token)->authenticate();

        return response()->json([
            'access_token' => $token,
            'token_type' => 'bearer',
            'expires_in' => (int) config('jwt.ttl') * 60,
            'user' => [
                'id' => $user->id,
                'name' => $user->name,
                'email' => $user->email,
            ],
        ], $status);
    }
}

<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Models\User;

class UserManagementController extends Controller
{
    // Admin melihat seluruh pengguna
    public function index()
    {
        $users = User::select(
            'id',
            'name',
            'email',
            'phone',
            'role',
            'is_blocked',
            'created_at'
        )
            ->latest()
            ->paginate(20);

        return response()->json([
            'data' => $users,
        ]);
    }

    // Admin memblokir pengguna
    public function block(User $user)
    {
        if ($user->id === auth('api')->id()) {
            return response()->json([
                'message' => 'Admin tidak dapat memblokir akunnya sendiri',
            ], 422);
        }

        if ($user->role === 'admin') {
            return response()->json([
                'message' => 'Akun admin tidak dapat diblokir melalui fitur ini',
            ], 422);
        }

        if ($user->is_blocked) {
            return response()->json([
                'message' => 'Pengguna sudah diblokir',
            ], 422);
        }

        $user->update([
            'is_blocked' => true,
        ]);

        return response()->json([
            'message' => 'Pengguna berhasil diblokir',
            'user' => [
                'id' => $user->id,
                'name' => $user->name,
                'is_blocked' => $user->is_blocked,
            ],
        ]);
    }

    // Admin membuka blokir pengguna
    public function unblock(User $user)
    {
        if ($user->role === 'admin') {
            return response()->json([
                'message' => 'Akun admin tidak perlu dibuka blokir melalui fitur ini',
            ], 422);
        }

        if (!$user->is_blocked) {
            return response()->json([
                'message' => 'Pengguna tidak sedang diblokir',
            ], 422);
        }

        $user->update([
            'is_blocked' => false,
        ]);

        return response()->json([
            'message' => 'Blokir pengguna berhasil dibuka',
            'user' => [
                'id' => $user->id,
                'name' => $user->name,
                'is_blocked' => $user->is_blocked,
            ],
        ]);
    }
}

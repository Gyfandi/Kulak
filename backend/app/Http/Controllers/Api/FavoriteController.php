<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Favorite;
use App\Models\Item;

class FavoriteController extends Controller
{
    // Menampilkan daftar favorit milik pengguna
    public function index()
    {
        $user = auth('api')->user();

        $favorites = Favorite::with('item.user:id,name,phone,avatar_url')
            ->where('user_id', $user->id)
            ->latest()
            ->get()
            ->filter(fn ($favorite) => $favorite->item !== null)
            ->map(fn ($favorite) => $this->formatItem($favorite->item))
            ->values();

        return response()->json([
            'data' => $favorites,
        ]);
    }

    // Menambahkan barang ke daftar favorit
    public function store(Item $item)
    {
        $user = auth('api')->user();

        if ($item->status !== 'active') {
            return response()->json([
                'message' => 'Barang tidak tersedia',
            ], 404);
        }

        $favorite = Favorite::firstOrCreate([
            'user_id' => $user->id,
            'item_id' => $item->id,
        ]);

        return response()->json([
            'message' => $favorite->wasRecentlyCreated
                ? 'Barang berhasil ditambahkan ke favorit'
                : 'Barang sudah ada di favorit',
            'is_favorite' => true,
        ], $favorite->wasRecentlyCreated ? 201 : 200);
    }

    // Menghapus barang dari daftar favorit
    public function destroy(Item $item)
    {
        $user = auth('api')->user();

        $favorite = Favorite::where('user_id', $user->id)
            ->where('item_id', $item->id)
            ->first();

        if (!$favorite) {
            return response()->json([
                'message' => 'Barang tidak ditemukan di daftar favorit',
            ], 404);
        }

        $favorite->delete();

        return response()->json([
            'message' => 'Barang berhasil dihapus dari favorit',
            'is_favorite' => false,
        ]);
    }

    // Menyamakan format data dengan Product Flutter
    private function formatItem(object $item): array
    {
        return [
            'id' => $item->id,
            'name' => $item->name,
            'description' => $item->description,
            'price' => (int) $item->price,
            'seller_name' => $item->user?->name ?? 'Penjual',
            'seller_phone' => $item->user?->phone,
            'seller_avatar_url' => $item->user?->avatar_url,
            'location' => $item->location,
            'image_url' => $item->image_url,
            'latitude' => $item->latitude,
            'longitude' => $item->longitude,
            'status' => $item->status,
        ];
    }
}

<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Item;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class ItemController extends Controller
{
    /**
     * Menampilkan seluruh barang aktif.
     */
    public function index()
    {
        $items = Item::with('user:id,name,phone,avatar_url')
            ->where('status', 'active')
            ->latest()
            ->get()
            ->map(fn ($item) => $this->formatItem($item));

        return response()->json([
            'data' => $items,
        ]);
    }

    /**
     * Menampilkan seluruh iklan milik pengguna yang sedang login.
     */
    public function myItems()
    {
        $user = auth('api')->user();

        $items = Item::with('user:id,name,phone,avatar_url')
            ->where('user_id', $user->id)
            ->latest()
            ->get()
            ->map(fn ($item) => $this->formatItem($item));

        return response()->json([
            'data' => $items,
        ]);
    }

    /**
     * Menampilkan detail satu barang.
     */
    public function show(Item $item)
    {
        $item->load('user:id,name,phone,avatar_url');

        return response()->json(
            $this->formatItem($item)
        );
    }

    /**
     * Menambahkan barang baru.
     */
    public function store(Request $request)
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'price' => ['required', 'integer', 'min:0'],
            'description' => ['nullable', 'string'],
            'location' => ['nullable', 'string', 'max:255'],
            'latitude' => ['nullable', 'numeric', 'between:-90,90'],
            'longitude' => ['nullable', 'numeric', 'between:-180,180'],
            'image' => ['nullable', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
        ]);

        $user = auth('api')->user();

        $imagePath = null;

        if ($request->hasFile('image')) {
            $imagePath = $request->file('image')
                ->store('items', 'public');
        }

        $item = Item::create([
            'user_id' => $user->id,
            'name' => $validated['name'],
            'price' => $validated['price'],
            'description' => $validated['description'] ?? '',
            'location' => $validated['location'] ?? 'Lokasi tidak tersedia',
            'latitude' => $validated['latitude'] ?? null,
            'longitude' => $validated['longitude'] ?? null,
            'image_url' => $imagePath
                ? url(Storage::url($imagePath))
                : null,
            'status' => 'active',
        ]);

        $item->load('user:id,name,phone,avatar_url');

        return response()->json([
            'message' => 'Barang berhasil ditambahkan',
            'item' => $this->formatItem($item),
        ], 201);
    }

    /**
     * Memperbarui barang milik pengguna.
     */
    public function update(Request $request, Item $item)
    {
        $user = auth('api')->user();

        if ($item->user_id !== $user->id) {
            return response()->json([
                'message' => 'Kamu tidak memiliki izin untuk mengubah barang ini',
            ], 403);
        }

        $validated = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'max:255'],
            'price' => ['sometimes', 'required', 'integer', 'min:0'],
            'description' => ['sometimes', 'nullable', 'string'],
            'location' => ['sometimes', 'nullable', 'string', 'max:255'],
            'latitude' => ['sometimes', 'nullable', 'numeric', 'between:-90,90'],
            'longitude' => ['sometimes', 'nullable', 'numeric', 'between:-180,180'],
            'image' => ['sometimes', 'nullable', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
            'status' => ['sometimes', 'required', 'in:active,sold'],
        ]);

        if ($request->hasFile('image')) {
            if ($item->image_url) {
                $oldPath = parse_url($item->image_url, PHP_URL_PATH);
                $oldPath = str_replace('/storage/', '', $oldPath);

                Storage::disk('public')->delete($oldPath);
            }

            $imagePath = $request->file('image')
                ->store('items', 'public');

            $validated['image_url'] = url(Storage::url($imagePath));
        }

        unset($validated['image']);

        $item->update($validated);
        $item->load('user:id,name,phone,avatar_url');

        return response()->json([
            'message' => 'Barang berhasil diperbarui',
            'item' => $this->formatItem($item),
        ]);
    }

    /**
     * Menghapus barang milik pengguna.
     */
    public function destroy(Item $item)
    {
        $user = auth('api')->user();

        if ($item->user_id !== $user->id) {
            return response()->json([
                'message' => 'Kamu tidak memiliki izin untuk menghapus barang ini',
            ], 403);
        }

        if ($item->image_url) {
            $oldPath = parse_url($item->image_url, PHP_URL_PATH);
            $oldPath = str_replace('/storage/', '', $oldPath);

            Storage::disk('public')->delete($oldPath);
        }

        $item->delete();

        return response()->json([
            'message' => 'Barang berhasil dihapus',
        ]);
    }

    /**
     * Format JSON agar sesuai dengan Product.fromJson() Flutter.
     */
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

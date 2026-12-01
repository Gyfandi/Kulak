<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Models\Item;
use Illuminate\Support\Facades\Storage;

class ItemModerationController extends Controller
{
    // Admin melihat seluruh postingan barang
    public function index()
    {
        $items = Item::with('user:id,name,email')
            ->latest()
            ->paginate(20);

        return response()->json([
            'data' => $items,
        ]);
    }

    // Admin menghapus postingan yang melanggar aturan
    public function destroy(Item $item)
    {
        // Hapus gambar dari storage jika tersedia
        if ($item->image_url) {
            $path = parse_url($item->image_url, PHP_URL_PATH);
            $storagePath = str_replace('/storage/', '', $path);

            Storage::disk('public')->delete($storagePath);
        }

        $item->delete();

        return response()->json([
            'message' => 'Postingan barang berhasil dihapus oleh admin',
        ]);
    }
}

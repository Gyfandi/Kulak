<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Report;
use App\Models\Item;
use Illuminate\Http\Request;

class ReportController extends Controller
{
    // Menampilkan daftar laporan milik pengguna
    public function index()
    {
        $user = auth('api')->user();

        $reports = Report::with('item:id,name,image_url,price')
            ->where('user_id', $user->id)
            ->latest()
            ->get();

        return response()->json([
            'data' => $reports,
        ]);
    }

    // Membuat laporan barang
    public function store(Request $request, Item $item)
    {
        $validated = $request->validate([
            'reason' => 'required|string|max:255',
            'detail' => 'nullable|string|max:2000',
        ]);

        if ($item->user_id === auth('api')->id()) {
            return response()->json([
                'message' => 'Kamu tidak dapat melaporkan barang milik sendiri',
            ], 422);
        }

        $report = Report::create([
            'user_id' => auth('api')->id(),
            'item_id' => $item->id,
            'reason' => $validated['reason'],
            'detail' => $validated['detail'] ?? null,
            'status' => 'pending',
        ]);

        $report->load('item:id,name,image_url,price');

        return response()->json([
            'message' => 'Laporan berhasil dikirim',
            'report' => $report,
        ], 201);
    }

    // Menampilkan detail laporan milik pengguna
    public function show(Report $report)
    {
        if ($report->user_id !== auth('api')->id()) {
            return response()->json([
                'message' => 'Kamu tidak memiliki izin untuk melihat laporan ini',
            ], 403);
        }

        $report->load('item:id,name,image_url,price');

        return response()->json([
            'report' => $report,
        ]);
    }
}

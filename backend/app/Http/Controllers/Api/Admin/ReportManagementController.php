<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Models\Report;
use Illuminate\Http\Request;

class ReportManagementController extends Controller
{
    // Admin melihat seluruh laporan pengguna
    public function index()
    {
        $reports = Report::with([
            'user:id,name,email',
            'item:id,name,image_url,price',
        ])
            ->latest()
            ->get();

        return response()->json([
            'data' => $reports,
        ]);
    }

    // Admin melihat detail laporan
    public function show(Report $report)
    {
        $report->load([
            'user:id,name,email',
            'item:id,name,image_url,price',
        ]);

        return response()->json([
            'report' => $report,
        ]);
    }

    // Admin mengubah status laporan
    public function updateStatus(Request $request, Report $report)
    {
        $validated = $request->validate([
            'status' => 'required|string|in:pending,reviewed,resolved,rejected',
        ]);

        $report->update([
            'status' => $validated['status'],
        ]);

        return response()->json([
            'message' => 'Status laporan berhasil diperbarui',
            'report' => $report->fresh()->load([
                'user:id,name,email',
                'item:id,name,image_url,price',
            ]),
        ]);
    }
}

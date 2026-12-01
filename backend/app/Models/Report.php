<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Report extends Model
{
    protected $fillable = [
        'user_id',
        'item_id',
        'reason',
        'detail',
        'status',
    ];

    // Laporan dibuat oleh satu pengguna
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    // Laporan ditujukan kepada satu barang
    public function item(): BelongsTo
    {
        return $this->belongsTo(Item::class);
    }
}

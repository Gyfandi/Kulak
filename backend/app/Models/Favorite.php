<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Favorite extends Model
{
    protected $fillable = [
        'user_id',
        'item_id',
    ];

    // Favorit dimiliki oleh satu pengguna
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    // Favorit mengarah kepada satu barang
    public function item(): BelongsTo
    {
        return $this->belongsTo(Item::class);
    }
}

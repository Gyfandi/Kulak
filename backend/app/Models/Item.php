<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Item extends Model
{
    protected $fillable = [
        'user_id',
        'name',
        'description',
        'price',
        'image_url',
        'location',
        'latitude',
        'longitude',
        'status',
    ];

    protected function casts(): array
    {
        return [
            'price' => 'integer',
            'latitude' => 'decimal:7',
            'longitude' => 'decimal:7',
        ];
    }

    // Barang dimiliki oleh satu pengguna
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    // Barang dapat disimpan sebagai favorit oleh banyak pengguna
    public function favorites(): HasMany
    {
        return $this->hasMany(Favorite::class);
    }

    // Barang dapat memiliki banyak laporan
    public function reports(): HasMany
    {
        return $this->hasMany(Report::class);
    }
}

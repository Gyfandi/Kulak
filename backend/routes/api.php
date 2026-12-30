
<?php

use Illuminate\Support\Facades\Route;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\ItemController;
use App\Http\Controllers\Api\FavoriteController;
use App\Http\Controllers\Api\ReportController;
use App\Http\Controllers\Api\Admin\ReportManagementController;
use App\Http\Controllers\Api\Admin\UserManagementController;
use App\Http\Controllers\Api\Admin\ItemModerationController;

/*
|--------------------------------------------------------------------------
| Temporary Maintenance Routes
|--------------------------------------------------------------------------
*/

// Menjalankan migration database Rimbra.
Route::post('/maintenance/run-migrations', function (Request $request) {
    $token = (string) config('services.migration_token');
    $providedToken = (string) $request->header('X-Migration-Token');

    if (
        $token === '' ||
        !hash_equals($token, $providedToken)
    ) {
        abort(404);
    }

    try {
        $exitCode = Artisan::call('migrate', [
            '--force' => true,
        ]);

        return response()->json([
            'success' => $exitCode === 0,
            'output' => Artisan::output(),
        ], $exitCode === 0 ? 200 : 500);

    } catch (\Throwable $e) {
        report($e);

        return response()->json([
            'success' => false,
            'error_type' => get_class($e),
            'error' => $e->getMessage(),
        ], 500);
    }
});

// Menguji koneksi database sumber Filess.
Route::get('/maintenance/test-import-connection', function (Request $request) {
    $token = (string) config('services.migration_token');
    $providedToken = (string) $request->header('X-Migration-Token');

    if (
        $token === '' ||
        !hash_equals($token, $providedToken)
    ) {
        abort(404);
    }

    try {
        $db = DB::connection('import_source');

        return response()->json([
            'success' => true,
            'tables' => [
                'users' => $db->table('users')->count(),
                'items' => $db->table('items')->count(),
                'favorites' => $db->table('favorites')->count(),
                'reports' => $db->table('reports')->count(),
            ],
        ]);

    } catch (\Throwable $e) {
        return response()->json([
            'success' => false,
            'error_type' => get_class($e),
            'error' => $e->getMessage(),
        ], 500);
    }
});


/*
|--------------------------------------------------------------------------
| Temporary Data Import Route
|--------------------------------------------------------------------------
*/

Route::post('/maintenance/import-data', function (Request $request) {
    $token = (string) config('services.migration_token');
    $providedToken = (string) $request->header('X-Migration-Token');

    if (
        $token === '' ||
        !hash_equals($token, $providedToken)
    ) {
        abort(404);
    }

    try {
        $source = DB::connection('import_source');
        $target = DB::connection();

        $tables = [
            'users',
            'items',
            'favorites',
            'reports',
        ];

        // Pastikan database tujuan masih kosong.
        foreach ($tables as $table) {
            $count = $target->table($table)->count();

            if ($count > 0) {
                return response()->json([
                    'success' => false,
                    'message' => "Tabel {$table} tidak kosong. Import dibatalkan.",
                    'existing_records' => $count,
                ], 409);
            }
        }

        $result = DB::transaction(function () use ($source, $target, $tables) {
            $imported = [];

            foreach ($tables as $table) {
                $rows = $source->table($table)
                    ->orderBy('id')
                    ->get()
                    ->map(fn ($row) => (array) $row)
                    ->all();

                if (!empty($rows)) {
                    foreach (array_chunk($rows, 100) as $chunk) {
                        $target->table($table)->insert($chunk);
                    }
                }

                $imported[$table] = count($rows);
            }

            return $imported;
        });

        return response()->json([
            'success' => true,
            'message' => 'Import data berhasil.',
            'imported' => $result,
        ]);

    } catch (\Throwable $e) {
        report($e);

        return response()->json([
            'success' => false,
            'error_type' => get_class($e),
            'error' => $e->getMessage(),
        ], 500);
    }
});


/*
|--------------------------------------------------------------------------
| Authentication Routes
|--------------------------------------------------------------------------
*/

Route::prefix('auth')->group(function () {
    Route::post('/register', [AuthController::class, 'register']);
    Route::post('/login', [AuthController::class, 'login']);
    Route::post('/refresh', [AuthController::class, 'refresh']);

    Route::post('/logout', [AuthController::class, 'logout'])
        ->middleware('auth:api');
});

/*
|--------------------------------------------------------------------------
| Public Item Routes
|--------------------------------------------------------------------------
*/

Route::get('/items', [ItemController::class, 'index']);
Route::get('/items/{item}', [ItemController::class, 'show']);

/*
|--------------------------------------------------------------------------
| Authenticated Routes
|--------------------------------------------------------------------------
*/

Route::middleware(['auth:api', 'not_blocked'])->group(function () {

    // Profile
    Route::get('/me', [AuthController::class, 'me']);
    Route::put('/me', [AuthController::class, 'updateMe']);
    Route::put('/me/password', [AuthController::class, 'updatePassword']);
    Route::post('/me/avatar', [AuthController::class, 'updateAvatar']);

    // Items
    Route::get('/items/mine', [ItemController::class, 'myItems']);
    Route::post('/items', [ItemController::class, 'store']);
    Route::put('/items/{item}', [ItemController::class, 'update']);
    Route::delete('/items/{item}', [ItemController::class, 'destroy']);

    // Favorites
    Route::get('/favorites', [FavoriteController::class, 'index']);
    Route::post('/favorites/{item}', [FavoriteController::class, 'store']);
    Route::delete('/favorites/{item}', [FavoriteController::class, 'destroy']);

    // Reports
    Route::get('/reports', [ReportController::class, 'index']);
    Route::post('/reports/{item}', [ReportController::class, 'store']);
    Route::get('/reports/{report}', [ReportController::class, 'show']);

    // Admin
    Route::prefix('admin')->middleware('admin')->group(function () {

        Route::get('/reports', [ReportManagementController::class, 'index']);
        Route::get('/reports/{report}', [ReportManagementController::class, 'show']);
        Route::patch('/reports/{report}/status', [ReportManagementController::class, 'updateStatus']);

        Route::get('/users', [UserManagementController::class, 'index']);
        Route::patch('/users/{user}/block', [UserManagementController::class, 'block']);
        Route::patch('/users/{user}/unblock', [UserManagementController::class, 'unblock']);

        Route::get('/items', [ItemModerationController::class, 'index']);
        Route::delete('/items/{item}', [ItemModerationController::class, 'destroy']);
    });
});

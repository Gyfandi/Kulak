<?php

use Illuminate\Support\Facades\Route;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Artisan;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\ItemController;
use App\Http\Controllers\Api\FavoriteController;
use App\Http\Controllers\Api\ReportController;
use App\Http\Controllers\Api\Admin\ReportManagementController;
use App\Http\Controllers\Api\Admin\UserManagementController;
use App\Http\Controllers\Api\Admin\ItemModerationController;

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

Route::prefix('auth')->group(function () {
    Route::post('/register', [AuthController::class, 'register']);
    Route::post('/login', [AuthController::class, 'login']);
    Route::post('/refresh', [AuthController::class, 'refresh']);
    Route::post('/logout', [AuthController::class, 'logout'])
        ->middleware('auth:api');
});

Route::get('/items', [ItemController::class, 'index']);
Route::middleware(['auth:api', 'not_blocked'])
    ->get('/items/mine', [ItemController::class, 'myItems']);
Route::get('/items/{item}', [ItemController::class, 'show']);

Route::middleware(['auth:api', 'not_blocked'])->group(function () {

    Route::get('/me', [AuthController::class, 'me']);
    Route::put('/me', [AuthController::class, 'updateMe']);
    Route::put('/me/password', [AuthController::class, 'updatePassword']);
    Route::post('/me/avatar', [AuthController::class, 'updateAvatar']);

    Route::post('/items', [ItemController::class, 'store']);
    Route::put('/items/{item}', [ItemController::class, 'update']);
    Route::delete('/items/{item}', [ItemController::class, 'destroy']);

    Route::get('/favorites', [FavoriteController::class, 'index']);
    Route::post('/favorites/{item}', [FavoriteController::class, 'store']);
    Route::delete('/favorites/{item}', [FavoriteController::class, 'destroy']);

    Route::get('/reports', [ReportController::class, 'index']);
    Route::post('/reports/{item}', [ReportController::class, 'store']);
    Route::get('/reports/{report}', [ReportController::class, 'show']);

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

    Route::get('/maintenance/test-import-connection', function (Request $request) {
    $token = (string) config('services.migration_token');
    $providedToken = (string) $request->header('X-Migration-Token');

    if ($token === '' || !hash_equals($token, $providedToken)) {
        abort(404);
    }

    try {
        $db = \Illuminate\Support\Facades\DB::connection('import_source');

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

});

<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class CheckBlockedUser
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = auth('api')->user();

        if ($user && $user->is_blocked) {
            return response()->json([
                'message' => 'Akun kamu telah diblokir. Silakan hubungi admin.',
            ], 403);
        }

        return $next($request);
    }
}

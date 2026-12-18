<?php

namespace App\Http\Middleware;

use App\Models\User;
use Closure;
use Illuminate\Http\Request;
use PHPOpenSourceSaver\JWTAuth\Facades\JWTAuth;
use Symfony\Component\HttpFoundation\Response;

class EnsureJwtPasswordUnchanged
{
    public function handle(
        Request $request,
        Closure $next
    ): Response {
        $user = $request->user();

        if (!$user instanceof User) {
            return response()->json([
                'message' => 'Unauthenticated.',
            ], 401);
        }

        try {
            $payload = JWTAuth::parseToken()->getPayload();

            $tokenFingerprint = $payload->get('pwdv');

            $currentFingerprint =
                $user->getJwtPasswordFingerprint();

            if (
                !is_string($tokenFingerprint) ||
                !hash_equals(
                    $currentFingerprint,
                    $tokenFingerprint
                )
            ) {
                return response()->json([
                    'message' =>
                        'Sesi login sudah tidak berlaku. '
                        . 'Silakan login kembali.',
                ], 401);
            }
        } catch (\Throwable $exception) {
            return response()->json([
                'message' => 'Token JWT tidak valid.',
            ], 401);
        }

        return $next($request);
    }
}

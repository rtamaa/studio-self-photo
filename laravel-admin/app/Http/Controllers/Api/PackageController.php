<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Package;
use Illuminate\Http\Request;

class PackageController extends Controller
{
    /**
     * GET /api/packages
     */
    public function index()
    {
        $packages = Package::query()
            ->latest()
            ->get();

        return response()->json([
            'message' => 'List paket berhasil diambil',
            'data' => $packages
        ]);
    }

    /**
     * GET /api/packages/{package}
     */
    public function show(Package $package)
    {
        return response()->json([
            'message' => 'Detail paket berhasil diambil',
            'data' => $package
        ]);
    }
}
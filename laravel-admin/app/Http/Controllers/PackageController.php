<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Models\Package;
use App\Models\Booking;

class PackageController extends Controller
{
    public function index()
    {
        $packages = Package::where('is_active', 1)->get();

        return response()->json([
            'message' => 'success',
            'data' => $packages
        ]);
    }

    public function show($id)
    {
        $package = Package::find($id);

        if (!$package) {
            return response()->json([
                'message' => 'Package not found'
            ], 404);
        }

        return response()->json([
            'message' => 'success',
            'data' => $package
        ]);
    }

    public function availableSlots(Request $request, $id)
    {
        $request->validate([
            'date' => 'required|date'
        ]);

        $package = Package::find($id);

        if (!$package) {
            return response()->json([
                'message' => 'Package not found'
            ], 404);
        }

        $date = $request->date;

        $allSlots = [
            '09:00',
            '10:00',
            '11:00',
            '13:00',
            '14:00',
            '15:00',
            '16:00',
        ];

        $booked = Booking::where('package_id', $id)
            ->where('booking_date', $date)
            ->whereIn('booking_status', ['pending', 'confirmed'])
            ->pluck('start_time')
            ->toArray();

        $available = array_values(array_diff($allSlots, $booked));

        return response()->json([
            'message' => 'success',
            'date' => $date,
            'available_slots' => $available
        ]);
    }
}
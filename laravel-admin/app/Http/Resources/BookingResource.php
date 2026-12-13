<?php

namespace App\Http\Resources;

use BackedEnum;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class BookingResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,

            'user' => $this->whenLoaded('user', function () {
                return [
                    'id' => $this->user?->id,
                    'name' => $this->user?->name,
                    'email' => $this->user?->email,
                ];
            }),

            'package' => $this->whenLoaded('package', function () {
                return [
                    'id' => $this->package?->id,
                    'name' => $this->package?->name,
                    'slug' => $this->package?->slug ?? null,
                    'price' => $this->package?->price ?? null,
                    'duration' => $this->package?->duration ?? null,
                ];
            }),

            'booking_date' => optional($this->booking_date)->format('Y-m-d'),
            'start_time' => $this->formatTime($this->start_time),
            'end_time' => $this->formatTime($this->end_time),

            'special_request' => $this->special_request,
            'booking_status' => $this->enumValue($this->booking_status),

            'paid_at' => optional($this->paid_at)->format('Y-m-d H:i:s'),
            'cancellation_reason' => $this->cancellation_reason,

            'created_at' => optional($this->created_at)->format('Y-m-d H:i:s'),
            'updated_at' => optional($this->updated_at)->format('Y-m-d H:i:s'),
        ];
    }

    private function enumValue($value): mixed
    {
        return $value instanceof BackedEnum ? $value->value : $value;
    }

    private function formatTime($time): ?string
    {
        if (! $time) {
            return null;
        }

        return substr((string) $time, 0, 5);
    }
}
<?php

namespace App\Http\Requests\Api;

use Illuminate\Foundation\Http\FormRequest;

class StoreBookingRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    protected function prepareForValidation(): void
    {
        // Flutter menggunakan 'date',
        // sedangkan database menggunakan 'booking_date'.
        if ($this->has('date') && !$this->has('booking_date')) {
            $this->merge([
                'booking_date' => $this->input('date'),
            ]);
        }
    }

    public function rules(): array
    {
        return [
            'package_id' => [
                'required',
                'integer',
                'exists:packages,id',
            ],
            'booking_date' => [
                'required',
                'date_format:Y-m-d',
                'after_or_equal:today',
            ],
            'start_time' => [
                'required',
                'date_format:H:i',
            ],
            'special_request' => [
                'nullable',
                'string',
                'max:1000',
            ],
        ];
    }

    public function messages(): array
    {
        return [
            'package_id.required' => 'Paket wajib dipilih.',
            'package_id.exists' => 'Paket tidak ditemukan.',

            'booking_date.required' => 'Tanggal booking wajib diisi.',
            'booking_date.date_format' => 'Format tanggal harus YYYY-MM-DD.',
            'booking_date.after_or_equal' => 'Tanggal booking tidak boleh sebelum hari ini.',

            'start_time.required' => 'Jam mulai wajib diisi.',
            'start_time.date_format' => 'Format jam mulai harus HH:MM.',

            'special_request.max' => 'Permintaan khusus maksimal 1000 karakter.',
        ];
    }
}

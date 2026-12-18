@extends('components.layouts.app')

@section('content')

@php
use Illuminate\Support\Facades\Cache;

/*
|--------------------------------------------------------------------------
| OPTIMIZED CACHE (MINIMAL QUERY VPS)
|--------------------------------------------------------------------------
*/

$stats = Cache::remember('home_stats', 300, function () {
    return [
        'booking' => \App\Models\Booking::where(
            'booking_status', 'confirmed'
        )->count(),
        'package' => \App\Models\Package::count(),
        'user' => \App\Models\User::count(),
    ];
});

$packages = Cache::remember('home_packages', 300, function () {
    return \App\Models\Package::where('is_active', true)
        ->orderBy('sort_order')
        ->get();
});

$steps = Cache::remember('home_steps', 300, function () {
    return \App\Models\BookingStep::orderBy(
        'step_number'
    )->get();
});

$reviews = Cache::remember('home_reviews', 300, function () {
    return \App\Models\Review::select(
        'id',
        'user_id',
        'rating',
        'comment'
    )
        ->with(['user:id,name'])
        ->where('status', 'approved')
        ->latest()
        ->take(6)
        ->get();
});

/*
|--------------------------------------------------------------------------
| SAFE BOOKING TO REVIEW (GUEST SAFE)
|--------------------------------------------------------------------------
*/

$bookingToReview = null;

if (auth()->check()) {
    $bookingToReview = Cache::remember(
        'home_booking_to_review_' . auth()->id(),
        300,
        function () {
            return \App\Models\Booking::where(
                'user_id', auth()->id()
            )
                ->where('booking_status', 'confirmed')
                ->whereDoesntHave('review')
                ->latest()
                ->first();
        }
    );
}

@endphp

<style>
    @keyframes float {
        0%, 100% {
            transform: translateY(0px);
        }

        50% {
            transform: translateY(-10px);
        }
    }

    @keyframes bounce-slow {
        0%, 100% {
            transform: translateY(0);
        }

        50% {
            transform: translateY(-8px);
        }
    }

    @keyframes pulse-glow {
        0%, 100% {
            box-shadow: 0 0 5px rgba(0, 0, 0, 0.1);
        }

        50% {
            box-shadow: 0 0 20px rgba(0, 0, 0, 0.2);
        }
    }

    .floating-emoji {
        animation: float 3s ease-in-out infinite;
        will-change: transform;
    }

    .bounce-emoji {
        animation: bounce-slow 2s ease-in-out infinite;
        will-change: transform;
    }

    .card-hover {
        transition: all 0.3s ease;
    }

    .card-hover:hover {
        transform: translateY(-8px);
        box-shadow: 0 20px 40px rgba(0, 0, 0, 0.1);
    }

    .btn-pulse {
        animation: pulse-glow 2s infinite;
    }

    .btn-pulse:hover {
        animation: none;
        transform: scale(1.05);
    }

    /*
    |--------------------------------------------------------------------------
    | FOTO PAKET
    |--------------------------------------------------------------------------
    */

    .package-image-wrapper {
        position: relative;
        width: 100%;
        height: 230px;
        overflow: hidden;
        background: #FCE4EC;
    }

    .package-image {
        width: 100%;
        height: 100%;
        object-fit: cover;
        display: block;
        transition: transform 0.4s ease;
    }

    .card-hover:hover .package-image {
        transform: scale(1.06);
    }

    .package-image-placeholder {
        width: 100%;
        height: 100%;
        display: flex;
        flex-direction: column;
        align-items: center;
        justify-content: center;
        color: #DB2777;
    }

    .package-image-placeholder span {
        font-size: 42px;
        margin-bottom: 8px;
    }

    .package-image-placeholder p {
        font-size: 12px;
        color: #6B7280;
    }

    .package-card {
        display: flex;
        flex-direction: column;
        height: 100%;
        overflow: hidden;
    }

    .package-card-content {
        display: flex;
        flex-direction: column;
        flex-grow: 1;
    }

    .package-booking-button {
        margin-top: auto;
    }
</style>

<div
    class="relative overflow-hidden"
    style="background:#FCE4EC;"
>

    {{-- ====================================== --}}
    {{-- BACKGROUND --}}
    {{-- ====================================== --}}

    <div class="absolute inset-0 opacity-20 pointer-events-none">
        <div class="absolute top-10 left-10 text-4xl sm:text-6xl floating-emoji">
            📸
        </div>

        <div class="absolute top-20 right-20 text-3xl sm:text-5xl bounce-emoji">
            ✨
        </div>

        <div class="absolute bottom-10 left-1/4 text-5xl sm:text-7xl floating-emoji">
            🎨
        </div>

        <div class="absolute bottom-20 right-1/3 text-4xl sm:text-6xl bounce-emoji">
            🌟
        </div>

        <div class="absolute top-1/3 left-1/3 text-3xl sm:text-4xl floating-emoji">
            🦄
        </div>

        <div class="absolute bottom-1/3 right-1/4 text-4xl sm:text-5xl bounce-emoji">
            🌈
        </div>
    </div>

    {{-- ====================================== --}}
    {{-- HERO --}}
    {{-- ====================================== --}}

    <div
        class="relative"
        style="background:#F8BBD0;"
    >

        <div class="max-w-6xl mx-auto px-4 py-14 sm:py-20 text-center">

            <div class="text-5xl sm:text-7xl mb-6">
                📸
            </div>

            <h1 class="text-3xl sm:text-5xl md:text-6xl font-black text-black mb-4">
                Studio Self-Photo ✨
            </h1>

            <p class="text-base sm:text-xl mb-2">
                "Abadikan senyum terbaikmu!"
            </p>

            <p class="text-black/70 mb-6 sm:mb-8 text-sm sm:text-base">
                Self photo studio anti ribet 🎉
            </p>

            <a
                href="{{ route('booking.calendar') }}"
                class="bg-black text-white px-6 sm:px-8 py-3 sm:py-4 rounded-full font-bold inline-block"
            >
                Booking Sekarang →
            </a>

            {{-- ================================== --}}
            {{-- STATISTIK --}}
            {{-- ================================== --}}

            <div class="mt-10 sm:mt-12 flex flex-col sm:flex-row justify-center gap-6 sm:gap-8 text-sm">

                <div>
                    <p class="text-xl font-bold">
                        {{ $stats['booking'] }}
                    </p>
                    <p>Booking</p>
                </div>

                <div>
                    <p class="text-xl font-bold">
                        {{ $stats['package'] }}
                    </p>
                    <p>Paket</p>
                </div>

                <div>
                    <p class="text-xl font-bold">
                        {{ $stats['user'] }}
                    </p>
                    <p>User</p>
                </div>

            </div>

        </div>

    </div>

    {{-- ====================================== --}}
    {{-- PACKAGE - FOTO DARI FILAMENT ADMIN --}}
    {{-- ====================================== --}}

    <div class="max-w-6xl mx-auto px-4 py-16">

        <h2 class="text-2xl sm:text-3xl font-bold text-center mb-8">
            📦 Paket Foto
        </h2>

        <div class="grid grid-cols-1 md:grid-cols-3 gap-6">

            @foreach($packages as $p)

                <div class="bg-white rounded-xl shadow text-center card-hover package-card">

                    {{-- ================================= --}}
                    {{-- FOTO PAKET --}}
                    {{-- ================================= --}}

                    <div class="package-image-wrapper">

                        @if($p->image_url)

                            <img
                                src="{{ $p->image_url }}"
                                alt="Foto {{ $p->name }}"
                                class="package-image"
                                loading="lazy"
                                onerror="this.style.display='none'; this.nextElementSibling.style.display='flex';"
                            >

                            <div
                                class="package-image-placeholder"
                                style="display:none;"
                            >
                                <span>📷</span>
                                <p>Foto tidak dapat dimuat</p>
                            </div>

                        @else

                            <div class="package-image-placeholder">
                                <span>📷</span>
                                <p>Foto belum tersedia</p>
                            </div>

                        @endif

                    </div>

                    {{-- ================================= --}}
                    {{-- INFORMASI PAKET --}}
                    {{-- ================================= --}}

                    <div class="p-6 package-card-content">

                        {{-- NAMA PAKET --}}

                        <h3 class="font-bold text-lg">
                            {{ $p->name }}
                        </h3>

                        {{-- HARGA --}}

                        <p class="text-gray-500 mt-2">
                            {{ $p->formatted_price }}
                        </p>

                        {{-- DESKRIPSI --}}

                        @if($p->description)

                            <p class="text-sm text-gray-600 mt-2">
                                {{ trim(strip_tags(html_entity_decode($p->description, ENT_QUOTES | ENT_HTML5, 'UTF-8'))) }}
                            </p>

                        @endif

                        {{-- KAPASITAS --}}

                        <p class="text-gray-500 text-sm mt-2">
                            👥 Max {{ $p->max_people }} orang
                        </p>

                        {{-- TOMBOL PILIH PAKET --}}

                        <div class="package-booking-button">

                            <a
                                href="{{ route('booking.calendar') }}"
                                class="mt-4 inline-block bg-black text-white px-4 py-2 rounded"
                            >
                                Pilih
                            </a>

                        </div>

                    </div>

                </div>

            @endforeach

        </div>

    </div>

    {{-- ====================================== --}}
    {{-- STEPS --}}
    {{-- ====================================== --}}

    <div class="max-w-6xl mx-auto px-4 py-16">

        <h2 class="text-2xl sm:text-3xl font-bold text-center mb-2">
            📋 Cara Mudah Booking
        </h2>

        <p class="text-center text-black/60 mb-10">
            Hanya 4 langkah mudah! 🚀
        </p>

        <div class="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-4 gap-6">

            @forelse($steps as $step)

                <div class="text-center">

                    <div class="text-4xl mb-3">
                        {{ $step->icon }}
                    </div>

                    <div class="bg-pink-100 w-10 h-10 rounded-full flex items-center justify-center mx-auto mb-3 text-sm font-bold text-pink-600">
                        {{ $step->step_number }}
                    </div>

                    <p class="font-semibold">
                        {{ $step->title }}
                    </p>

                    <p class="text-sm text-black/50">
                        {{ $step->description }}
                    </p>

                </div>

            @empty

                <div class="col-span-4 text-center text-gray-500">
                    Belum ada data step booking
                </div>

            @endforelse

        </div>

    </div>

    {{-- ====================================== --}}
    {{-- REVIEW SYSTEM --}}
    {{-- ====================================== --}}

    <div class="max-w-6xl mx-auto px-4 py-16">

        <h2 class="text-3xl font-bold text-center mb-6">
            ⭐ Review Pengguna
        </h2>

        {{-- REVIEW FORM --}}

        @auth

            @if($bookingToReview)

                <form
                    action="{{ route('review.store') }}"
                    method="POST"
                    class="bg-white p-6 rounded-xl shadow mb-10 max-w-2xl mx-auto"
                >

                    @csrf

                    <input
                        type="hidden"
                        name="booking_id"
                        value="{{ $bookingToReview->id }}"
                    >

                    <select
                        name="rating"
                        class="border w-full p-2 mb-3"
                    >
                        <option value="5">⭐⭐⭐⭐⭐</option>
                        <option value="4">⭐⭐⭐⭐</option>
                        <option value="3">⭐⭐⭐</option>
                        <option value="2">⭐⭐</option>
                        <option value="1">⭐</option>
                    </select>

                    <textarea
                        name="comment"
                        class="border w-full p-3"
                        placeholder="Tulis review..."
                    ></textarea>

                    <button class="mt-3 bg-black text-white px-4 py-2 rounded w-full">
                        Kirim Review
                    </button>

                </form>

            @endif

        @endauth

        {{-- ================================== --}}
        {{-- LIST REVIEW --}}
        {{-- ================================== --}}

        <div class="flex flex-wrap justify-center gap-4 px-4">

            @foreach($reviews as $review)

                <div class="bg-white p-6 rounded-2xl shadow-md w-full max-w-sm mx-auto">

                    <div class="text-yellow-400 mb-2">
                        {{ str_repeat('⭐', $review->rating) }}
                    </div>

                    <p class="text-gray-600 text-sm">
                        "{{ $review->comment }}"
                    </p>

                    @php
                        $name = optional($review->user)->name ?? 'User';

                        $maskedName = strlen($name) <= 2
                            ? substr($name, 0, 1) . '*'
                            : substr($name, 0, 1)
                                . str_repeat('*', max(strlen($name) - 2, 3))
                                . substr($name, -1);
                    @endphp

                    <p class="mt-3 font-bold">
                        {{ $maskedName }}
                    </p>

                </div>

            @endforeach

        </div>

    </div>

    {{-- ====================================== --}}
    {{-- FEEDBACK --}}
    {{-- ====================================== --}}

    <div class="max-w-4xl mx-auto px-4 py-16">

        <h2 class="text-3xl font-bold text-center mb-6">
            💬 Kritik &amp; Saran
        </h2>

        <form
            action="{{ route('feedback.store') }}"
            method="POST"
            class="bg-white p-6 rounded-xl shadow"
        >

            @csrf

            @guest

                <input
                    type="text"
                    name="name"
                    class="w-full border p-3 mb-3"
                    placeholder="Nama (opsional)"
                >

            @endguest

            <textarea
                name="message"
                class="w-full border p-3"
                placeholder="Tulis kritik & saran..."
                required
            ></textarea>

            <button class="mt-3 bg-pink-600 text-white px-4 py-2 rounded">
                Kirim
            </button>

        </form>

    </div>

    {{-- ====================================== --}}
    {{-- CTA --}}
    {{-- ====================================== --}}

    <div class="max-w-4xl mx-auto px-4 py-16 text-center">

        <div class="bg-black rounded-3xl p-8 md:p-12 shadow-2xl transform hover:scale-105 transition-all duration-500">

            <div class="flex justify-center mb-4">

                <div class="flex gap-2 flex-wrap justify-center">

                    <span class="text-3xl sm:text-4xl md:text-5xl animate-bounce inline-block">
                        📸
                    </span>

                    <span class="text-3xl sm:text-4xl md:text-5xl animate-bounce inline-block">
                        🎉
                    </span>

                    <span class="text-3xl sm:text-4xl md:text-5xl animate-bounce inline-block">
                        ✨
                    </span>

                    <span class="text-3xl sm:text-4xl md:text-5xl animate-bounce inline-block">
                        🌟
                    </span>

                    <span class="text-3xl sm:text-4xl md:text-5xl animate-bounce inline-block">
                        🦄
                    </span>

                </div>

            </div>

            <h2 class="text-3xl md:text-4xl font-bold text-white mb-4">
                Siap Abadikan Momen Spesialmu?
            </h2>

            <p class="text-pink-200 text-lg mb-8">
                Jangan sampai kehabisan slot!
                Booking sekarang sebelum kepleset! 😜
            </p>

            <div class="flex flex-col sm:flex-row gap-4 justify-center">

                <a
                    href="{{ route('booking.calendar') }}"
                    class="bg-white text-black px-8 py-4 rounded-full font-bold text-lg btn-pulse"
                >
                    🎯 Booking Sekarang →
                </a>

                @guest

                    <a
                        href="{{ route('register') }}"
                        class="bg-pink-600 text-white px-8 py-4 rounded-full font-bold text-lg"
                    >
                        📝 Daftar Dulu Yuk! ✨
                    </a>

                @endguest

            </div>

            <p class="text-pink-200 text-sm mt-6">
                *Garansi puas atau foto ulang gratis!
                (syarat &amp; ketentuan berlaku)
            </p>

        </div>

    </div>

    {{-- ====================================== --}}
    {{-- FOOTER --}}
    {{-- ====================================== --}}

    <div class="bg-pink-200 py-8 mt-10">

        <div class="max-w-6xl mx-auto px-4 text-center">

            <div class="flex justify-center gap-4 mb-4 text-2xl">

                <span>📸</span>
                <span>🎨</span>
                <span>✨</span>
                <span>💖</span>
                <span>🌟</span>

            </div>

            <p class="text-black/60 text-sm">
                © {{ date('Y') }} Studio Self-Photo
            </p>

            <p class="text-black/40 text-xs mt-2">
                Made with
                <span class="text-pink-500">❤️</span>
                for happy moments
            </p>

        </div>

    </div>

</div>

@endsection

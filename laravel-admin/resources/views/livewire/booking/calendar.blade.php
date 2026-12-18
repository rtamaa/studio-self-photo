<div wire:poll.5s="refreshSlots">

    <div class="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8 py-8">

        <div class="bg-white rounded-2xl shadow-xl overflow-hidden">

            {{-- ========================================= --}}
            {{-- HEADER --}}
            {{-- ========================================= --}}
            <div class="bg-gradient-to-r from-pink-500 to-rose-500 px-6 py-6">
                <h1 class="text-xl md:text-2xl font-bold text-white">
                    📸 Pilih Jadwal Foto
                </h1>
            </div>

            {{-- ========================================= --}}
            {{-- MONTH & YEAR --}}
            {{-- ========================================= --}}
            <div class="p-6 flex flex-col sm:flex-row gap-4 sm:items-center border-b">

                {{-- PILIH BULAN --}}
                <select
                    wire:model="currentMonth"
                    class="border rounded-xl px-4 py-2 w-full sm:w-auto
                           focus:ring-2 focus:ring-pink-300"
                >
                    @for($m = 1; $m <= 12; $m++)
                        <option value="{{ $m }}">
                            {{ \Carbon\Carbon::create()->month($m)->format('F') }}
                        </option>
                    @endfor
                </select>

                {{-- PILIH TAHUN --}}
                <select
                    wire:model="currentYear"
                    class="border rounded-xl px-4 py-2 w-full sm:w-[140px]
                           focus:ring-2 focus:ring-pink-300"
                >
                    @for($y = date('Y'); $y <= date('Y') + 10; $y++)
                        <option value="{{ $y }}">
                            {{ $y }}
                        </option>
                    @endfor
                </select>

            </div>

            {{-- ========================================= --}}
            {{-- CALENDAR HEADER --}}
            {{-- ========================================= --}}
            <div class="p-6 border-b">

                <div class="grid grid-cols-7 text-center font-semibold text-sm mb-3">
                    <div>Sen</div>
                    <div>Sel</div>
                    <div>Rab</div>
                    <div>Kam</div>
                    <div>Jum</div>
                    <div>Sab</div>
                    <div>Min</div>
                </div>

                {{-- ===================================== --}}
                {{-- CALENDAR GRID --}}
                {{-- ===================================== --}}
                <div class="grid grid-cols-7 gap-2">

                    @foreach($calendarDays as $day)

                        @php
                            $isSelected = $selectedDate == $day['date'];

                            $isOutside = !$day['isCurrentMonth'];

                            /*
                            |--------------------------------------------------------------------------
                            | WARNA TANGGAL
                            |--------------------------------------------------------------------------
                            | Selected : Pink + angka putih
                            | Outside  : Abu-abu
                            | Normal   : Putih + angka gelap
                            |--------------------------------------------------------------------------
                            */

                            if ($isSelected) {
                                $dateClass = 'bg-pink-600 text-white font-bold shadow-md ring-2 ring-pink-300';
                            } elseif ($isOutside) {
                                $dateClass = 'bg-gray-50 text-gray-400 hover:bg-gray-100';
                            } else {
                                $dateClass = 'bg-white text-gray-800 hover:bg-pink-100 hover:text-pink-700';
                            }
                        @endphp

                        <button
                            type="button"
                            wire:key="calendar-day-{{ $day['date'] }}"
                            wire:click="selectDate('{{ $day['date'] }}')"
                            aria-pressed="{{ $isSelected ? 'true' : 'false' }}"
                            class="aspect-square flex items-center justify-center
                                   rounded-xl text-sm transition-colors duration-200
                                   focus:outline-none focus:ring-2 focus:ring-pink-400
                                   {{ $dateClass }}"
                        >
                            {{ $day['day'] }}
                        </button>

                    @endforeach

                </div>

            </div>

            {{-- ========================================= --}}
            {{-- PACKAGE --}}
            {{-- ========================================= --}}
            <div class="p-6 border-b">

                <h2 class="font-semibold mb-4">
                    📦 Pilih Paket:
                </h2>

                <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">

                    @forelse($packages as $package)

                        <div
                            wire:click="$set('selectedPackage', {{ $package->id }})"
                            class="border rounded-xl p-4 cursor-pointer transition

                            {{ $selectedPackage == $package->id
                                ? 'bg-pink-50 border-pink-500 shadow'
                                : 'hover:border-pink-300' }}"
                        >

                            <h3 class="font-bold text-lg">
                                {{ $package->name }}
                            </h3>

                            <p class="text-pink-600 font-bold">
                                {{ $package->formatted_price }}
                            </p>

                            <p class="text-gray-500 text-sm">
                                ⏱️ {{ $package->duration }} menit
                            </p>

                        </div>

                    @empty

                        <p class="text-gray-500 text-center col-span-3">
                            Belum ada paket tersedia
                        </p>

                    @endforelse

                </div>

            </div>

            {{-- ========================================= --}}
            {{-- SLOT --}}
            {{-- ========================================= --}}
            @if($selectedPackage)

                <div class="p-6">

                    <h3 class="font-semibold mb-4">
                        🕒 Slot {{ \Carbon\Carbon::parse($selectedDate)->format('d M Y') }}
                    </h3>

                    @if(count($availableSlots) > 0)

                        <div class="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-5 gap-3">

                            @foreach($availableSlots as $slot)

                                @php
                                    $status = $slot['status'] ?? 'available';
                                @endphp

                                <button
                                    type="button"
                                    @if($status !== 'blocked')
                                        wire:click="selectSlot('{{ $slot['start'] }}')"
                                    @endif
                                    class="p-3 rounded-xl text-center text-sm transition

                                    @if($status == 'available')
                                        bg-green-50 border border-green-300 hover:bg-green-100
                                    @elseif($status == 'pending')
                                        bg-yellow-100 border border-yellow-400
                                    @elseif($status == 'confirmed')
                                        bg-blue-100 border border-blue-400
                                    @elseif($status == 'blocked')
                                        bg-gray-200 text-gray-500
                                    @endif

                                    {{ $selectedSlot == $slot['start']
                                        ? 'ring-2 ring-pink-500'
                                        : '' }}"
                                >

                                    <div class="font-semibold">
                                        {{ $slot['display'] }}
                                    </div>

                                    <div class="text-xs mt-1">
                                        {{ ucfirst($status) }}
                                    </div>

                                    @if($status === 'blocked' && !empty($slot['reason']))

                                        <div class="text-xs text-red-500 mt-1">
                                            🚧 {{ $slot['reason'] }}
                                        </div>

                                    @endif

                                </button>

                            @endforeach

                        </div>

                    @else

                        <p class="text-gray-500">
                            Tidak ada slot tersedia
                        </p>

                    @endif

                </div>

            @endif

            {{-- ========================================= --}}
            {{-- FORM BOOKING --}}
            {{-- ========================================= --}}
            @if($showBookingForm && $selectedPackage && $selectedSlot)

                <div class="border-t p-6 bg-gray-50">

                    @livewire('booking.booking-form', [
                        'packageId' => $selectedPackage,
                        'bookingDate' => $selectedDate,
                        'startTime' => $selectedSlot,
                    ])

                </div>

            @endif

        </div>

    </div>

</div>

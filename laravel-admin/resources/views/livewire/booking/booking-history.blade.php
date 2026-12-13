<div>
    <div class="max-w-4xl mx-auto px-4 py-8">

        <div class="bg-white rounded-xl shadow-lg overflow-hidden">

            {{-- HEADER --}}
            <div class="bg-gradient-to-r from-pink-500 to-rose-500 px-6 py-6">
                <h1 class="text-2xl font-bold text-white">
                    Riwayat Booking
                </h1>
            </div>

            <div class="p-6">

                {{-- FILTER BUTTON --}}
                <div class="flex flex-wrap gap-2 mb-6">

                    <button wire:click="$set('statusFilter','all')"
                        class="px-3 py-1 rounded-full border text-sm transition
                        {{ $statusFilter === 'all' ? 'bg-pink-500 text-white border-pink-500' : 'hover:bg-gray-100' }}">
                        Semua
                    </button>

                    <button wire:click="$set('statusFilter','confirmed')"
                        class="px-3 py-1 rounded-full border text-sm transition
                        {{ $statusFilter === 'confirmed' ? 'bg-green-500 text-white border-green-500' : 'hover:bg-green-50' }}">
                        Confirmed
                    </button>

                    <button wire:click="$set('statusFilter','pending')"
                        class="px-3 py-1 rounded-full border text-sm transition
                        {{ $statusFilter === 'pending' ? 'bg-yellow-500 text-white border-yellow-500' : 'hover:bg-yellow-50' }}">
                        Menunggu
                    </button>

                    {{-- 🔥 TAMBAHAN: DIBATALKAN --}}
                    <button wire:click="$set('statusFilter','cancelled')"
                        class="px-3 py-1 rounded-full border text-sm transition
                        {{ $statusFilter === 'cancelled' ? 'bg-red-500 text-white border-red-500' : 'hover:bg-red-50' }}">
                        Dibatalkan
                    </button>

                </div>

                {{-- LIST BOOKING --}}
                @forelse($this->bookings as $booking)

                    @php
                        $status = $booking->booking_status?->value ?? $booking->booking_status;
                    @endphp

                    <div class="border rounded-xl p-4 mb-4 bg-white shadow-sm hover:shadow-md transition">

                        {{-- TOP SECTION --}}
                        <div class="flex justify-between">

                            <div>
                                <p class="text-xs text-gray-400">#{{ $booking->id }}</p>

                                <h3 class="font-semibold mt-1">
                                    {{ $booking->package?->name }}
                                </h3>

                                <p class="text-sm text-gray-600 mt-1">
                                    {{ $booking->booking_date?->format('d M Y') }}
                                    •
                                    {{ \Carbon\Carbon::parse($booking->start_time)->format('H:i') }}
                                </p>

                                <p class="font-bold text-pink-600 mt-2">
                                    {{ $booking->package?->formatted_price }}
                                </p>
                            </div>

                        </div>

                        {{-- BOTTOM SECTION (STATUS + ACTION) --}}
                        <div class="mt-3 flex items-center justify-between">

                            {{-- STATUS BADGE --}}
                            <span class="inline-flex items-center px-2 py-0.5 text-xs rounded-full whitespace-nowrap
                                @if($status === 'confirmed')
                                    bg-green-100 text-green-700
                                @elseif($status === 'waiting_confirmation')
                                    bg-yellow-100 text-yellow-700
                                @elseif($status === 'pending')
                                    bg-yellow-100 text-yellow-700
                                @elseif($status === 'cancelled')
                                    bg-red-100 text-red-700
                                @else
                                    bg-gray-100 text-gray-700
                                @endif
                            ">
                                {{ $booking->booking_status?->label() ?? ucfirst($status) }}
                            </span>

                            {{-- CANCEL BUTTON --}}
                            @if(in_array($status, ['pending', 'waiting_confirmation']))
                                <button
                                    wire:click="cancelBooking({{ $booking->id }})"
                                    class="text-xs text-red-500 hover:text-red-700">
                                    Batalkan
                                </button>
                            @endif

                        </div>

                    </div>

                @empty

                    <div class="text-center py-10 text-gray-500">
                        Belum ada riwayat booking.
                    </div>

                @endforelse

            </div>

        </div>

    </div>
</div>
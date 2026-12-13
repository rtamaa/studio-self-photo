<?php

namespace App\Filament\Admin\Resources;

use App\Filament\Admin\Resources\BookingResource\Pages;
use App\Models\Booking;
use App\Models\Package;
use App\Enums\BookingStatus;
use App\Services\SlotService;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;

class BookingResource extends Resource
{
    protected static ?string $model = Booking::class;

    protected static ?string $navigationIcon = 'heroicon-o-calendar-days';
    protected static ?string $navigationLabel = 'Booking';
    protected static ?string $navigationGroup = 'Transaksi';
    protected static ?int $navigationSort = 1;

    public static function form(Form $form): Form
    {
        return $form->schema([
            Forms\Components\Select::make('user_id')
                ->relationship('user', 'name')
                ->required(),

            // PACKAGE
            Forms\Components\Select::make('package_id')
                ->relationship('package', 'name')
                ->required()
                ->reactive()
                ->afterStateUpdated(function ($state, callable $set) {
                    $package = Package::with('room')->find($state);
                    $set('room_id', $package?->room_id);
                    $set('start_time', null);
                })
                ->afterStateHydrated(function ($state, callable $set, $record) {
                    if ($record?->package_id) {
                        $set('room_id', Package::find($record->package_id)?->room_id);
                    }
                }),

            // ROOM: SOURCE OF TRUTH
            Forms\Components\Hidden::make('room_id')
                ->dehydrated(true),

            // ROOM DISPLAY ONLY
            Forms\Components\Select::make('room_display')
                ->label('Room')
                ->options(function (callable $get) {
                    $package = Package::with('room')->find($get('package_id'));
                    return $package?->room
                        ? [$package->room->id => $package->room->name]
                        : [];
                })
                ->disabled()
                ->dehydrated(false),

            Forms\Components\DatePicker::make('booking_date')
                ->required()
                ->minDate(now()->addDay())
                ->reactive()
                ->afterStateUpdated(fn ($set) => $set('start_time', null)),

            // AVAILABLE SLOTS
            Forms\Components\Select::make('start_time')
                ->label('Available Slots')
                ->options(function (callable $get, SlotService $slotService) {
                    $package = Package::with('room')->find($get('package_id'));
                    $date = $get('booking_date');
                    if (! $package || ! $date) {
                        return [];
                    }
                    $slots = $slotService->getAvailableSlots(
                        date: $date,
                        package: $package
                    );
                    return collect($slots)->mapWithKeys(fn ($slot) => [
                        $slot['start'] => $slot['display'],
                    ])->toArray();
                })
                ->required()
                ->reactive(),

            Forms\Components\Textarea::make('special_request'),

            // Status awal untuk booking yang dibuat dari Filament.
            // Pada halaman Edit, nilai ini TIDAK dikirim kembali ke model.
            // Perubahan status hanya boleh lewat proses verifikasi pembayaran.
            Forms\Components\Hidden::make('booking_status')
                ->default(BookingStatus::PENDING->value)
                ->dehydrated(fn (string $operation): bool => $operation === 'create'),

            Forms\Components\Placeholder::make('booking_status_display')
                ->label('Status Booking')
                ->content(fn (?Booking $record): string =>
                    $record?->booking_status?->label() ?? BookingStatus::PENDING->label()
                ),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('id')->sortable(),
                Tables\Columns\TextColumn::make('user.name'),
                Tables\Columns\TextColumn::make('package.name'),
                Tables\Columns\TextColumn::make('room_name')
                    ->state(fn (Booking $record) =>
                        $record->package?->room?->name ?? '-'
                    ),
                Tables\Columns\TextColumn::make('booking_date')->date('d M Y'),
                Tables\Columns\TextColumn::make('start_time')
                    ->formatStateUsing(fn ($state, $record) =>
                        $state . ' - ' . $record->end_time
                    ),
                Tables\Columns\BadgeColumn::make('booking_status')
                    ->formatStateUsing(fn ($state) => $state?->label() ?? $state),
            ])
            // Tidak ada tombol konfirmasi langsung.
            // Konfirmasi hanya melalui verifikasi pembayaran manual di Payments.
            ->actions([
                Tables\Actions\EditAction::make(),
            ])
            ->striped()
            ->paginated([10, 25, 50]);
    }

    public static function getPages(): array
    {
        return [
            'index' => Pages\ListBookings::route('/'),
            'create' => Pages\CreateBooking::route('/create'),
            'edit' => Pages\EditBooking::route('/{record}/edit'),
        ];
    }
}

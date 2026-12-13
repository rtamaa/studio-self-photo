<?php

namespace App\Filament\Admin\Resources;

use App\Enums\BookingStatus;
use App\Enums\PaymentStatus;
use App\Filament\Admin\Resources\PaymentResource\Pages;
use App\Models\BookingLog;
use App\Models\Payment;
use App\Services\PaymentVerificationService;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;
use Illuminate\Support\Facades\Auth;

class PaymentResource extends Resource
{
    protected static ?string $model = Payment::class;
    protected static ?string $navigationIcon = 'heroicon-o-credit-card';
    protected static ?string $navigationGroup = 'Transaksi';

    public static function form(Form $form): Form
    {
        return $form->schema([
            Forms\Components\Select::make('booking_id')
                ->relationship('booking', 'id')
                ->searchable()
                ->preload()
                ->required()
                ->disabled(fn (?Payment $record) => $record !== null),
            Forms\Components\TextInput::make('order_id')
                ->required()
                ->maxLength(255)
                ->disabled(fn (?Payment $record) => $record !== null),
            Forms\Components\TextInput::make('transaction_id')->maxLength(255),
            Forms\Components\TextInput::make('payment_type')->maxLength(255),
            Forms\Components\TextInput::make('gross_amount')
                ->numeric()
                ->required()
                ->disabled(fn (?Payment $record) => $record !== null),
            // Status dan paid_at hanya diubah melalui aksi verifikasi manual.
            Forms\Components\Select::make('status')
                ->options(collect(PaymentStatus::cases())
                    ->mapWithKeys(fn ($s) => [$s->value => $s->label()]))
                ->default(PaymentStatus::PENDING->value)
                ->disabled()
                ->dehydrated(false),
            Forms\Components\DateTimePicker::make('paid_at')
                ->disabled()
                ->dehydrated(false),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('order_id')->searchable(),
                Tables\Columns\TextColumn::make('booking.user.name')->label('Pelanggan'),
                Tables\Columns\TextColumn::make('gross_amount')->money('IDR'),
                Tables\Columns\BadgeColumn::make('status')
                    ->formatStateUsing(fn ($state) => $state instanceof PaymentStatus
                        ? $state->label()
                        : PaymentStatus::from($state)->label()),
                Tables\Columns\TextColumn::make('paid_at')->dateTime('d M Y H:i'),
            ])
            ->actions([
                Tables\Actions\Action::make('start_verification')
                    ->label('Mulai Verifikasi')
                    ->icon('heroicon-o-document-check')
                    ->color('warning')
                    ->requiresConfirmation()
                    ->modalDescription('Gunakan hanya setelah bukti transfer diterima melalui WhatsApp admin. Tidak ada file bukti yang diunggah ke aplikasi.')
                    ->visible(fn (Payment $record) =>
                        $record->status === PaymentStatus::PENDING
                        && $record->booking?->booking_status === BookingStatus::PENDING
                        && (auth()->user()?->can('update', $record) ?? false)
                        && (auth()->user()?->can('update', $record->booking) ?? false)
                    )
                    ->action(fn (Payment $record, PaymentVerificationService $service) =>
                        static::runVerification($record, $service, 'start')
                    ),
                Tables\Actions\Action::make('approve')
                    ->label('Setujui Pembayaran')
                    ->icon('heroicon-o-check-circle')
                    ->color('success')
                    ->requiresConfirmation()
                    ->modalDescription('Pastikan transfer benar-benar diterima dan cocok dengan nominal serta order ID. Tindakan ini akan mengonfirmasi booking.')
                    ->visible(fn (Payment $record) =>
                        $record->status === PaymentStatus::PENDING
                        && $record->booking?->booking_status === BookingStatus::WAITING_CONFIRMATION
                        && (auth()->user()?->can('update', $record) ?? false)
                        && (auth()->user()?->can('update', $record->booking) ?? false)
                    )
                    ->action(fn (Payment $record, PaymentVerificationService $service) =>
                        static::runVerification($record, $service, 'approve')
                    ),
                Tables\Actions\Action::make('reject')
                    ->label('Tolak Pembayaran')
                    ->icon('heroicon-o-x-circle')
                    ->color('danger')
                    ->requiresConfirmation()
                    ->modalDescription('Tolak hanya jika hasil pemeriksaan transfer tidak valid. Booking akan dibatalkan dan slot dapat dipesan kembali.')
                    ->visible(fn (Payment $record) =>
                        $record->status === PaymentStatus::PENDING
                        && $record->booking?->booking_status === BookingStatus::WAITING_CONFIRMATION
                        && (auth()->user()?->can('update', $record) ?? false)
                        && (auth()->user()?->can('update', $record->booking) ?? false)
                    )
                    ->action(fn (Payment $record, PaymentVerificationService $service) =>
                        static::runVerification($record, $service, 'reject')
                    ),
            ])
            ->defaultSort('created_at', 'desc');
    }

    protected static function runVerification(
        Payment $record,
        PaymentVerificationService $service,
        string $action
    ): void {
        abort_unless(
            (Auth::user()?->can('update', $record) ?? false)
            && $record->booking !== null
            && (Auth::user()?->can('update', $record->booking) ?? false),
            403
        );

        $result = $service->process($record, $action, (int) Auth::id());
        $notification = Notification::make()
            ->title($result['success'] ? 'Verifikasi berhasil' : 'Verifikasi gagal')
            ->body($result['message']);
        if ($result['success']) {
            $notification->success();
        } else {
            $notification->danger();
        }
        $notification->send();
    }

    // Dipertahankan dari resource lama; dieksekusi jika dipanggil oleh halaman terkait.
    public static function afterCreate($record): void
    {
        BookingLog::create([
            'booking_id' => $record->booking_id,
            'created_by' => Auth::id(),
            'action' => 'PAYMENT_CREATED',
            'description' => 'Admin membuat data payment',
            'new_data' => [
                'order_id' => $record->order_id,
                'gross_amount' => $record->gross_amount,
                'status' => $record->status,
            ],
            'ip_address' => request()->ip(),
            'user_agent' => request()->userAgent(),
        ]);
    }

    public static function afterSave($record): void
    {
        BookingLog::create([
            'booking_id' => $record->booking_id,
            'created_by' => Auth::id(),
            'action' => 'PAYMENT_UPDATED',
            'description' => 'Admin mengupdate payment',
            'new_data' => [
                'status' => $record->status,
                'paid_at' => $record->paid_at,
            ],
            'ip_address' => request()->ip(),
            'user_agent' => request()->userAgent(),
        ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => Pages\ListPayments::route('/'),
            'create' => Pages\CreatePayment::route('/create'),
            'edit' => Pages\EditPayment::route('/{record}/edit'),
        ];
    }
}

<?php

namespace App\Filament\Admin\Resources;

use App\Filament\Admin\Resources\PaymentSettingResource\Pages;
use App\Models\PaymentSetting;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;

class PaymentSettingResource extends Resource
{
    protected static ?string $model = PaymentSetting::class;

    protected static ?string $navigationIcon = 'heroicon-o-credit-card';

    protected static ?string $navigationLabel = 'Pengaturan Pembayaran';

    protected static ?string $modelLabel = 'Pengaturan Pembayaran';

    protected static ?string $pluralModelLabel = 'Pengaturan Pembayaran';

    protected static ?int $navigationSort = 30;

    public static function form(Form $form): Form
    {
        return $form->schema([
            Forms\Components\Section::make('Rekening Transfer Studio')
                ->description('Informasi ini akan digunakan pelanggan untuk pembayaran transfer manual.')
                ->schema([
                    Forms\Components\TextInput::make('bank_name')
                        ->label('Nama Bank')
                        ->required()
                        ->maxLength(100),
                    Forms\Components\TextInput::make('account_number')
                        ->label('Nomor Rekening')
                        ->required()
                        ->maxLength(50)
                        ->regex('/^[0-9]+$/')
                        ->helperText('Masukkan angka saja. Nol di depan tetap disimpan.'),
                    Forms\Components\TextInput::make('account_holder')
                        ->label('Nama Pemilik Rekening')
                        ->required()
                        ->maxLength(150),
                    Forms\Components\TextInput::make('whatsapp_number')
                        ->label('WhatsApp Admin')
                        ->required()
                        ->maxLength(20)
                        ->regex('/^62[1-9][0-9]{7,13}$/')
                        ->helperText('Format internasional tanpa tanda +, misalnya 6281234567890.'),
                    Forms\Components\Toggle::make('is_active')
                        ->label('Aktifkan Informasi Pembayaran')
                        ->default(false)
                        ->helperText('Aktifkan hanya setelah rekening dan WhatsApp sudah diperiksa.'),
                ])
                ->columns(2),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('bank_name')->label('Bank'),
                Tables\Columns\TextColumn::make('account_number')->label('Nomor Rekening'),
                Tables\Columns\TextColumn::make('account_holder')->label('Atas Nama'),
                Tables\Columns\TextColumn::make('whatsapp_number')->label('WhatsApp Admin'),
                Tables\Columns\IconColumn::make('is_active')->label('Aktif')->boolean(),
                Tables\Columns\TextColumn::make('updated_at')->label('Diperbarui')->dateTime('d/m/Y H:i'),
            ])
            ->actions([
                Tables\Actions\EditAction::make()->label('Ubah Pengaturan'),
            ])
            ->bulkActions([]);
    }

    public static function canCreate(): bool
    {
        return ! PaymentSetting::query()->exists();
    }

    public static function canDelete($record): bool
    {
        return false;
    }

    public static function canDeleteAny(): bool
    {
        return false;
    }

    public static function getPages(): array
    {
        return [
            'index' => Pages\ListPaymentSettings::route('/'),
        ];
    }
}

package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"log"
	"net/http"
	"strings"
	"time"
)

// PublicPaymentSettings contains only the payment instructions intended for customers.
type PublicPaymentSettings struct {
	BankName       string `json:"bank_name"`
	AccountNumber  string `json:"account_number"`
	AccountHolder  string `json:"account_holder"`
	WhatsAppNumber string `json:"whatsapp_number"`
}

type PaymentSettingsResponse struct {
	Success         bool                   `json:"success"`
	Configured      bool                   `json:"configured"`
	Message         string                 `json:"message"`
	PaymentSettings *PublicPaymentSettings `json:"payment_settings"`
}

// GET /api/payment-settings
// A public, read-only endpoint. Never expose inactive or incomplete instructions.
func paymentSettingsHandler(db *sql.DB) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json; charset=utf-8")
		w.Header().Set("Cache-Control", "no-store")

		respond := func(status int, payload PaymentSettingsResponse) {
			w.WriteHeader(status)
			_ = json.NewEncoder(w).Encode(payload)
		}

		ctx, cancel := context.WithTimeout(r.Context(), 5*time.Second)
		defer cancel()

		var bankName, accountNumber, accountHolder, whatsappNumber sql.NullString
		err := db.QueryRowContext(ctx, `
            SELECT bank_name, account_number, account_holder, whatsapp_number
            FROM payment_settings
            WHERE is_active = 1
            ORDER BY id ASC
            LIMIT 1
        `).Scan(&bankName, &accountNumber, &accountHolder, &whatsappNumber)

		if errors.Is(err, sql.ErrNoRows) {
			respond(http.StatusOK, PaymentSettingsResponse{
				Success: true, Configured: false,
				Message:         "Informasi pembayaran belum tersedia.",
				PaymentSettings: nil,
			})
			return
		}
		if err != nil {
			log.Printf("Gagal membaca payment_settings: %v", err)
			respond(http.StatusInternalServerError, PaymentSettingsResponse{
				Success: false, Configured: false,
				Message:         "Informasi pembayaran sementara tidak dapat dimuat.",
				PaymentSettings: nil,
			})
			return
		}

		settings := &PublicPaymentSettings{
			BankName:       strings.TrimSpace(bankName.String),
			AccountNumber:  strings.TrimSpace(accountNumber.String),
			AccountHolder:  strings.TrimSpace(accountHolder.String),
			WhatsAppNumber: strings.TrimSpace(whatsappNumber.String),
		}
		// Fail closed if an administrator accidentally activates incomplete data.
		if settings.BankName == "" || settings.AccountNumber == "" ||
			settings.AccountHolder == "" || settings.WhatsAppNumber == "" {
			respond(http.StatusOK, PaymentSettingsResponse{
				Success: true, Configured: false,
				Message:         "Informasi pembayaran belum lengkap.",
				PaymentSettings: nil,
			})
			return
		}

		respond(http.StatusOK, PaymentSettingsResponse{
			Success: true, Configured: true,
			Message:         "Informasi pembayaran tersedia.",
			PaymentSettings: settings,
		})
	}
}

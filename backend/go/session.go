package main

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"database/sql"
	"encoding/hex"
	"time"
)

// SessionToken berisi token yang akan diberikan kepada
// pelanggan setelah login berhasil.
type SessionToken struct {
	Token     string    `json:"token"`
	ExpiresAt time.Time `json:"expires_at"`
}

// createSession membuat token login baru dan
// menyimpan hash-nya ke MariaDB.
func createSession(
	ctx context.Context,
	db *sql.DB,
	userID int64,
) (*SessionToken, error) {

	// Buat token acak sepanjang 32 byte.
	tokenBytes := make([]byte, 32)

	if _, err := rand.Read(tokenBytes); err != nil {
		return nil, err
	}

	// Ubah token menjadi string hexadecimal.
	token := hex.EncodeToString(tokenBytes)

	// Simpan hash token, bukan token aslinya.
	hash := sha256.Sum256([]byte(token))
	tokenHash := hex.EncodeToString(hash[:])

	// Token berlaku selama 7 hari.
	expiresAt := time.Now().UTC().Add(7 * 24 * time.Hour)

	// Simpan sesi ke database.
	_, err := db.ExecContext(
		ctx,
		`INSERT INTO user_sessions
			(user_id, token_hash, expires_at)
		 VALUES (?, ?, ?)`,
		userID,
		tokenHash,
		expiresAt,
	)

	if err != nil {
		return nil, err
	}

	return &SessionToken{
		Token:     token,
		ExpiresAt: expiresAt,
	}, nil
}
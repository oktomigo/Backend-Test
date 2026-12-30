package handlers

import (
	"crypto/subtle"
	"database/sql"
	"encoding/base64"
	"fmt"
	"log"
	"net/http"
	"os"
	"strings"
	"time"

	"bioskop-api/config"
	"bioskop-api/models"

	"github.com/gin-gonic/gin"
	"github.com/golang-jwt/jwt/v5"
	"golang.org/x/crypto/argon2"
)

// dummy hash dipakai saat email tidak ditemukan untuk mencegah timing attack
var dummyHash = "$argon2id$v=19$m=65536,t=3,p=4$dV6halXDu6pg2jrrSyjeXg$yFvDDTUedrQI7PgISlIiKcWIpp3hppJLHEM2j2s6N0s"

func errorResponse(c *gin.Context, statusCode int, message string) {
	c.JSON(statusCode, gin.H{
		"status":  "error",
		"message": message,
	})
}

func verifyPassword(storedHash, plainPassword string) bool {
	// format: $argon2id$v=19$m=<mem>,t=<time>,p=<threads>$<salt_b64>$<hash_b64>
	parts := strings.Split(storedHash, "$")
	if len(parts) != 6 {
		return false
	}

	var memory uint32
	var timeCost uint32
	var threads uint8
	_, err := fmt.Sscanf(parts[3], "m=%d,t=%d,p=%d", &memory, &timeCost, &threads)
	if err != nil {
		return false
	}

	salt, err := base64.RawStdEncoding.DecodeString(parts[4])
	if err != nil {
		return false
	}

	decodedHash, err := base64.RawStdEncoding.DecodeString(parts[5])
	if err != nil {
		return false
	}

	keyLen := uint32(len(decodedHash))
	computed := argon2.IDKey([]byte(plainPassword), salt, timeCost, memory, threads, keyLen)

	return subtle.ConstantTimeCompare(computed, decodedHash) == 1
}

func generateToken(id, nama, email, role string) (string, error) {
	secret := os.Getenv("JWT_SECRET")
	now := time.Now()

	claims := jwt.MapClaims{
		"sub":   id,
		"nama":  nama,
		"email": email,
		"role":  role,
		"iss":   "bioskop-api",
		"aud":   jwt.ClaimStrings{"bioskop-client"},
		"iat":   now.Unix(),
		"exp":   now.Add(1 * time.Hour).Unix(),
		"jti":   fmt.Sprintf("%d", now.UnixNano()),
	}

	token := jwt.NewWithClaims(jwt.SigningMethodHS256, claims)
	return token.SignedString([]byte(secret))
}

func Login(c *gin.Context) {
	var req models.LoginRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{
			"status":  "error",
			"message": "Data yang dikirim tidak valid",
			"errors":  err.Error(),
		})
		return
	}

	req.Email = strings.ToLower(strings.TrimSpace(req.Email))

	var id, nama, email, passwordHash string
	var status bool
	var role = "pengguna"
	var found bool

	// cek tabel pengguna
	row := config.DB.QueryRow(
		`SELECT id, nama, email, password_hash, status FROM pengguna WHERE email = $1 LIMIT 1`,
		req.Email,
	)
	err := row.Scan(&id, &nama, &email, &passwordHash, &status)
	if err == nil {
		found = true
	}

	// jika tidak ada di pengguna, cek pengguna_admin
	if !found {
		var adminRole string
		row = config.DB.QueryRow(
			`SELECT id, nama, email, password_hash, status, role FROM pengguna_admin WHERE email = $1 LIMIT 1`,
			req.Email,
		)
		err = row.Scan(&id, &nama, &email, &passwordHash, &status, &adminRole)
		if err == nil {
			found = true
			role = adminRole
		} else if err != sql.ErrNoRows {
			log.Printf("ERROR query pengguna_admin: %v", err)
			errorResponse(c, http.StatusInternalServerError, "Terjadi kesalahan pada server, silakan coba lagi")
			return
		}
	}

	// timing attack prevention: tetap jalankan hash walau email tidak ditemukan
	hashToCheck := dummyHash
	if found {
		hashToCheck = passwordHash
	}

	passwordMatch := verifyPassword(hashToCheck, req.Password)

	if !found || !status || !passwordMatch {
		errorResponse(c, http.StatusUnauthorized, "Email atau password salah")
		return
	}

	tokenString, err := generateToken(id, nama, email, role)
	if err != nil {
		log.Printf("ERROR generate token: %v", err)
		errorResponse(c, http.StatusInternalServerError, "Terjadi kesalahan pada server, silakan coba lagi")
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Login berhasil",
		"data": gin.H{
			"token":      tokenString,
			"token_type": "Bearer",
			"expires_in": 3600,
			"user": gin.H{
				"id":    id,
				"nama":  nama,
				"email": email,
				"role":  role,
			},
		},
	})
}

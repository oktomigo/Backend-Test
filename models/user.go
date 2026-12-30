package models

type Pengguna struct {
	ID           string `json:"id"`
	Nama         string `json:"nama"`
	Email        string `json:"email"`
	PasswordHash string `json:"-"`
	Telepon      string `json:"telepon"`
	Status       bool   `json:"status"`
}

type PenggunaAdmin struct {
	ID           string `json:"id"`
	Nama         string `json:"nama"`
	Email        string `json:"email"`
	PasswordHash string `json:"-"`
	Status       bool   `json:"status"`
	Role         string `json:"role"`
}

type LoginRequest struct {
	Email    string `json:"email"    binding:"required,email"`
	Password string `json:"password" binding:"required,max=72"`
}

package models

type JadwalTayang struct {
	ID            string  `json:"id"`
	IDBioskop     string  `json:"id_bioskop"`
	IDStudio      string  `json:"id_studio"`
	IDFilm        string  `json:"id_film"`
	TanggalTayang string  `json:"tanggal_tayang"`
	WaktuMulai    string  `json:"waktu_mulai"`
	HargaTiket    float64 `json:"harga_tiket"`
	Status        string  `json:"status"`
}

type JadwalRequest struct {
	IDBioskop     string  `json:"id_bioskop"     binding:"required"`
	IDStudio      string  `json:"id_studio"      binding:"required"`
	IDFilm        string  `json:"id_film"        binding:"required"`
	TanggalTayang string  `json:"tanggal_tayang" binding:"required"`
	WaktuMulai    string  `json:"waktu_mulai"    binding:"required"`
	HargaTiket    float64 `json:"harga_tiket"    binding:"required,min=0"`
	Status        string  `json:"status"         binding:"required,oneof=aktif batal selesai"`
}

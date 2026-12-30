package handlers

import (
	"database/sql"
	"fmt"
	"log"
	"net/http"
	"time"

	"bioskop-api/config"
	"bioskop-api/models"

	"github.com/gin-gonic/gin"
)

func generateID(prefix string) string {
	return fmt.Sprintf("%s-%d", prefix, time.Now().UnixNano())
}

// GET /api/jadwal
func GetAllJadwal(c *gin.Context) {
	rows, err := config.DB.Query(`
		SELECT id, id_bioskop, id_studio, id_film,
		       tanggal_tayang::text, waktu_mulai::text, harga_tiket, status
		FROM jadwal_tayang
		ORDER BY tanggal_tayang, waktu_mulai
	`)
	if err != nil {
		log.Printf("ERROR GetAllJadwal: %v", err)
		errorResponse(c, http.StatusInternalServerError, "Terjadi kesalahan pada server")
		return
	}
	defer rows.Close()

	var list []models.JadwalTayang
	for rows.Next() {
		var j models.JadwalTayang
		if err := rows.Scan(&j.ID, &j.IDBioskop, &j.IDStudio, &j.IDFilm,
			&j.TanggalTayang, &j.WaktuMulai, &j.HargaTiket, &j.Status); err != nil {
			log.Printf("ERROR scan jadwal: %v", err)
			continue
		}
		list = append(list, j)
	}

	if list == nil {
		list = []models.JadwalTayang{}
	}

	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Data jadwal tayang berhasil diambil",
		"data":    list,
	})
}

// GET /api/jadwal/:id
func GetJadwalByID(c *gin.Context) {
	id := c.Param("id")

	var j models.JadwalTayang
	err := config.DB.QueryRow(`
		SELECT id, id_bioskop, id_studio, id_film,
		       tanggal_tayang::text, waktu_mulai::text, harga_tiket, status
		FROM jadwal_tayang
		WHERE id = $1
	`, id).Scan(&j.ID, &j.IDBioskop, &j.IDStudio, &j.IDFilm,
		&j.TanggalTayang, &j.WaktuMulai, &j.HargaTiket, &j.Status)

	if err == sql.ErrNoRows {
		errorResponse(c, http.StatusNotFound, "Jadwal tidak ditemukan")
		return
	}
	if err != nil {
		log.Printf("ERROR GetJadwalByID: %v", err)
		errorResponse(c, http.StatusInternalServerError, "Terjadi kesalahan pada server")
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Data jadwal tayang berhasil diambil",
		"data":    j,
	})
}

// POST /api/jadwal
func CreateJadwal(c *gin.Context) {
	var req models.JadwalRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{
			"status":  "error",
			"message": "Data yang dikirim tidak valid",
			"errors":  err.Error(),
		})
		return
	}

	id := generateID("JDWL")
	userID, _ := c.Get("user_id")

	_, err := config.DB.Exec(`
		INSERT INTO jadwal_tayang
		    (id, id_bioskop, id_studio, id_film, tanggal_tayang, waktu_mulai, harga_tiket, status, dibuat_oleh)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
	`, id, req.IDBioskop, req.IDStudio, req.IDFilm,
		req.TanggalTayang, req.WaktuMulai, req.HargaTiket, req.Status, userID)

	if err != nil {
		log.Printf("ERROR CreateJadwal: %v", err)
		errorResponse(c, http.StatusInternalServerError, "Gagal menyimpan jadwal")
		return
	}

	c.JSON(http.StatusCreated, gin.H{
		"status":  "success",
		"message": "Jadwal tayang berhasil dibuat",
		"data": gin.H{
			"id":             id,
			"id_bioskop":     req.IDBioskop,
			"id_studio":      req.IDStudio,
			"id_film":        req.IDFilm,
			"tanggal_tayang": req.TanggalTayang,
			"waktu_mulai":    req.WaktuMulai,
			"harga_tiket":    req.HargaTiket,
			"status":         req.Status,
		},
	})
}

// PUT /api/jadwal/:id
func UpdateJadwal(c *gin.Context) {
	id := c.Param("id")

	// cek dulu apakah jadwal ada
	var exists bool
	err := config.DB.QueryRow(`SELECT EXISTS(SELECT 1 FROM jadwal_tayang WHERE id = $1)`, id).Scan(&exists)
	if err != nil || !exists {
		errorResponse(c, http.StatusNotFound, "Jadwal tidak ditemukan")
		return
	}

	var req models.JadwalRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{
			"status":  "error",
			"message": "Data yang dikirim tidak valid",
			"errors":  err.Error(),
		})
		return
	}

	userID, _ := c.Get("user_id")

	_, err = config.DB.Exec(`
		UPDATE jadwal_tayang
		SET id_bioskop        = $1,
		    id_studio         = $2,
		    id_film           = $3,
		    tanggal_tayang    = $4,
		    waktu_mulai       = $5,
		    harga_tiket       = $6,
		    status            = $7,
		    diperbaharui_pada = NOW(),
		    diperbaharui_oleh = $8
		WHERE id = $9
	`, req.IDBioskop, req.IDStudio, req.IDFilm,
		req.TanggalTayang, req.WaktuMulai, req.HargaTiket, req.Status, userID, id)

	if err != nil {
		log.Printf("ERROR UpdateJadwal: %v", err)
		errorResponse(c, http.StatusInternalServerError, "Gagal memperbarui jadwal")
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Jadwal tayang berhasil diperbarui",
		"data": gin.H{
			"id":             id,
			"id_bioskop":     req.IDBioskop,
			"id_studio":      req.IDStudio,
			"id_film":        req.IDFilm,
			"tanggal_tayang": req.TanggalTayang,
			"waktu_mulai":    req.WaktuMulai,
			"harga_tiket":    req.HargaTiket,
			"status":         req.Status,
		},
	})
}

// DELETE /api/jadwal/:id
func DeleteJadwal(c *gin.Context) {
	id := c.Param("id")

	var exists bool
	err := config.DB.QueryRow(`SELECT EXISTS(SELECT 1 FROM jadwal_tayang WHERE id = $1)`, id).Scan(&exists)
	if err != nil || !exists {
		errorResponse(c, http.StatusNotFound, "Jadwal tidak ditemukan")
		return
	}

	_, err = config.DB.Exec(`DELETE FROM jadwal_tayang WHERE id = $1`, id)
	if err != nil {
		log.Printf("ERROR DeleteJadwal: %v", err)
		errorResponse(c, http.StatusInternalServerError, "Gagal menghapus jadwal")
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Jadwal tayang berhasil dihapus",
	})
}

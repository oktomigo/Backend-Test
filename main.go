package main

import (
	"fmt"
	"log"

	"bioskop-api/config"
	"bioskop-api/handlers"
	"bioskop-api/middleware"

	"github.com/gin-gonic/gin"
	"github.com/joho/godotenv"
)

func main() {
	if err := godotenv.Load(); err != nil {
		log.Fatal("Gagal load file .env")
	}

	config.ConnectDB()

	router := gin.Default()

	api := router.Group("/api")
	{
		// public
		api.POST("/login", handlers.Login)

		// protected — butuh JWT
		jadwal := api.Group("/jadwal")
		jadwal.Use(middleware.AuthRequired())
		{
			jadwal.GET("", handlers.GetAllJadwal)
			jadwal.GET("/:id", handlers.GetJadwalByID)
			jadwal.POST("", handlers.CreateJadwal)
			jadwal.PUT("/:id", handlers.UpdateJadwal)
			jadwal.DELETE("/:id", handlers.DeleteJadwal)
		}
	}

	port := "8080"
	fmt.Println("Server berjalan di http://localhost:" + port)
	if err := router.Run(":" + port); err != nil {
		log.Fatal("Gagal menjalankan server:", err)
	}
}

use axum::{
    http::StatusCode,
    routing::get,
    Json,
    Router,
};
use serde_json::{json, Value};
use sqlx::mysql::{MySqlConnectOptions, MySqlPoolOptions};
use sqlx::MySqlPool;
use std::{env, time::Duration};
use tokio::net::TcpListener;

// ==========================================
// HALAMAN UTAMA RUST API
// ==========================================

async fn home() -> Json<Value> {
    Json(json!({
        "success": true,
        "message": "Selamat datang di Rust API Studio Self-Photo!",
        "service": "Rust Backend"
    }))
}

// ==========================================
// HEALTH CHECK RUST API
// ==========================================

async fn health() -> Json<Value> {
    Json(json!({
        "success": true,
        "status": "healthy",
        "service": "Rust Backend"
    }))
}

// ==========================================
// HEALTH CHECK DATABASE MARIADB
// ==========================================

async fn db_health() -> (StatusCode, Json<Value>) {
    let result = async {
        let options = MySqlConnectOptions::new()
            .host(
                &env::var("DB_HOST")
                    .unwrap_or_else(|_| "127.0.0.1".to_string())
            )
            .port(
                env::var("DB_PORT")
                    .unwrap_or_else(|_| "3309".to_string())
                    .parse::<u16>()
                    .map_err(|e| e.to_string())?
            )
            .username(
                &env::var("DB_USER")
                    .map_err(|e| e.to_string())?
            )
            .password(
                &env::var("DB_PASSWORD")
                    .map_err(|e| e.to_string())?
            )
            .database(
                &env::var("DB_NAME")
                    .map_err(|e| e.to_string())?
            );

        let pool: MySqlPool = MySqlPoolOptions::new()
            .max_connections(2)
            .acquire_timeout(Duration::from_secs(5))
            .connect_with(options)
            .await
            .map_err(|e| e.to_string())?;

        let database: String =
            sqlx::query_scalar("SELECT DATABASE()")
                .fetch_one(&pool)
                .await
                .map_err(|e| e.to_string())?;

        pool.close().await;

        Ok::<String, String>(database)
    }
    .await;

    match result {
        Ok(database) => (
            StatusCode::OK,
            Json(json!({
                "success": true,
                "status": "connected",
                "database": database,
                "service": "Rust Backend"
            })),
        ),

        Err(_) => (
            StatusCode::SERVICE_UNAVAILABLE,
            Json(json!({
                "success": false,
                "status": "disconnected",
                "message": "Koneksi database tidak tersedia",
                "service": "Rust Backend"
            })),
        ),
    }
}

// ==========================================
// MENJALANKAN SERVER RUST
// ==========================================

#[tokio::main]
async fn main() {
    dotenvy::dotenv().ok();

    let app = Router::new()
        .route("/", get(home))
        .route("/api/health", get(health))
        .route("/api/db-health", get(db_health));

    let listener = TcpListener::bind("0.0.0.0:8081")
        .await
        .expect("Gagal membuka port 8081");

    println!("===================================");
    println!("STUDIO SELF-PHOTO - RUST BACKEND");
    println!("===================================");
    println!("Server: http://127.0.0.1:8081");
    println!("Health: http://127.0.0.1:8081/api/health");
    println!("Database: http://127.0.0.1:8081/api/db-health");

    axum::serve(listener, app)
        .await
        .expect("Server Rust gagal berjalan");
}


use axum::{
    routing::get,
    Json,
    Router,
};
use serde::Serialize;

// =========================================
// RUST API - STUDIO SELF-PHOTO
// =========================================
// Layanan Rust API yang terpisah dari
// Go API, FastAPI, dan Laravel.
//
// Belum terhubung ke MariaDB.
// =========================================

#[derive(Serialize)]
struct ApiResponse {
    app: &'static str,
    service: &'static str,
    message: &'static str,
}

#[derive(Serialize)]
struct HealthResponse {
    status: &'static str,
    service: &'static str,
    message: &'static str,
}

// =========================================
// ENDPOINT UTAMA
// =========================================
async fn home() -> Json<ApiResponse> {
    Json(ApiResponse {
        app: "Studio Self-Photo",
        service: "Rust API",
        message: "Rust API berhasil dijalankan",
    })
}

// =========================================
// HEALTH CHECK
// =========================================
async fn health_check() -> Json<HealthResponse> {
    Json(HealthResponse {
        status: "ok",
        service: "rust-api",
        message: "Layanan Rust API aktif",
    })
}

// =========================================
// MENJALANKAN SERVER
// =========================================
#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    let app = Router::new()
        .route("/", get(home))
        .route("/health", get(health_check));

    let listener =
        tokio::net::TcpListener::bind("127.0.0.1:8002").await?;

    println!("=========================================");
    println!("Studio Self-Photo - Rust API");
    println!("Server: http://127.0.0.1:8002");
    println!("Health: http://127.0.0.1:8002/health");
    println!("=========================================");

    axum::serve(listener, app).await?;

    Ok(())
}
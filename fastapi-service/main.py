from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

# =========================================
# FASTAPI - STUDIO SELF-PHOTO
# =========================================
# Layanan FastAPI terpisah dari Go API.
# Belum terhubung ke MariaDB.
# =========================================

app = FastAPI(
    title="Studio Self-Photo - FastAPI",
    description="Layanan FastAPI untuk Studio Self-Photo",
    version="1.0.0",
)

# =========================================
# PENGATURAN CORS UNTUK PENGEMBANGAN
# =========================================
app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:3000",
        "http://localhost:8000",
        "http://localhost:5173",
    ],
    allow_credentials=False,
    allow_methods=["GET"],
    allow_headers=["*"],
)

# =========================================
# HALAMAN UTAMA API
# =========================================
@app.get("/")
def home():
    return {
        "app": "Studio Self-Photo",
        "service": "FastAPI",
        "message": "FastAPI berhasil dijalankan",
    }


# =========================================
# HEALTH CHECK FASTAPI
# =========================================
@app.get("/health")
def health_check():
    return {
        "status": "ok",
        "service": "fastapi",
        "message": "Layanan FastAPI aktif",
    }
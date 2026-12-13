from fastapi import FastAPI

app = FastAPI(
    title="Studio Self-Photo FastAPI",
    description="Backend Python Studio Self-Photo",
    version="1.0.0"
)

@app.get("/")
def home():
    return {
        "success": True,
        "message": "Selamat datang di FastAPI Studio Self-Photo!",
        "service": "Python FastAPI Backend"
    }

@app.get("/api/health")
def health():
    return {
        "success": True,
        "status": "healthy",
        "service": "Python FastAPI Backend"
    }

from db import get_connection
from fastapi import HTTPException

@app.get("/api/db-health")
def db_health():
    try:
        with get_connection() as connection:
            with connection.cursor() as cursor:
                cursor.execute("SELECT DATABASE(), VERSION()")
                database, version = cursor.fetchone()

        return {
            "success": True,
            "status": "connected",
            "database": database,
            "version": version,
            "service": "FastAPI"
        }
    except Exception:
        raise HTTPException(
            status_code=503,
            detail="Koneksi database tidak tersedia"
        )


import os
from datetime import datetime, timedelta, timezone
from typing import Annotated

import jwt
from jwt.exceptions import InvalidTokenError
from dotenv import load_dotenv
from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer, OAuth2PasswordRequestForm
from pwdlib import PasswordHash

load_dotenv()

router = APIRouter(prefix="/api/auth", tags=["JWT Authentication"])

ALGORITHM = "HS256"
TOKEN_EXPIRE_MINUTES = 30
TOKEN_ISSUER = "studio-self-photo-fastapi"

password_hash = PasswordHash.recommended()
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/api/auth/token")


def get_settings():
    secret = os.environ["JWT_SECRET_KEY"]
    username = os.environ["JWT_USERNAME"]
    stored_hash = os.environ["JWT_PASSWORD_HASH"]

    if len(secret) < 32:
        raise RuntimeError("JWT_SECRET_KEY terlalu pendek")

    return secret, username, stored_hash


def create_access_token(username: str) -> str:
    secret, _, _ = get_settings()
    now = datetime.now(timezone.utc)

    payload = {
        "sub": username,
        "iss": TOKEN_ISSUER,
        "iat": now,
        "exp": now + timedelta(minutes=TOKEN_EXPIRE_MINUTES),
    }

    return jwt.encode(payload, secret, algorithm=ALGORITHM)


@router.post("/token")
def login(form_data: Annotated[OAuth2PasswordRequestForm, Depends()]):
    _, username, stored_hash = get_settings()

    password_valid = password_hash.verify(
        form_data.password,
        stored_hash,
    )

    if form_data.username != username or not password_valid:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Username atau password salah",
            headers={"WWW-Authenticate": "Bearer"},
        )

    token = create_access_token(username)

    return {
        "access_token": token,
        "token_type": "bearer",
        "expires_in": TOKEN_EXPIRE_MINUTES * 60,
    }


def get_current_user(
        token: Annotated[str, Depends(oauth2_scheme)]
) -> str:
    secret, configured_username, _ = get_settings()

    credentials_error = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Token tidak valid atau telah kedaluwarsa",
        headers={"WWW-Authenticate": "Bearer"},
    )

    try:
        payload = jwt.decode(
            token,
            secret,
            algorithms=[ALGORITHM],
            issuer=TOKEN_ISSUER,
            options={"require": ["sub", "exp", "iat", "iss"]},
        )

        username = payload.get("sub")

        if username != configured_username:
            raise credentials_error

        return username

    except InvalidTokenError:
        raise credentials_error


@router.get("/me")
def current_user(
        username: Annotated[str, Depends(get_current_user)]
):
    return {
        "success": True,
        "message": "JWT valid",
        "username": username,
        "service": "FastAPI",
    }
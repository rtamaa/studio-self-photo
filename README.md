\# Studio Self-Photo



\*\*Studio Self-Photo\*\* adalah aplikasi pemesanan studio foto berbasis mobile yang memudahkan pelanggan dalam memilih paket, menentukan jadwal, serta melakukan reservasi secara online.



Project ini mengintegrasikan aplikasi Flutter dengan layanan backend, database, dan dashboard admin untuk mengelola proses pemesanan hingga verifikasi pembayaran.



\## Fitur Utama



\- \*\*Autentikasi Pengguna\*\* — Registrasi, login, dan pengelolaan profil.

\- \*\*Reservasi Studio\*\* — Pemilihan paket foto, ruangan, tanggal, dan jadwal.

\- \*\*Riwayat Booking\*\* — Melihat detail serta status pemesanan.

\- \*\*Pembayaran Manual\*\* — Informasi transfer bank dan konfirmasi melalui WhatsApp.

\- \*\*Verifikasi Pembayaran\*\* — Admin dapat menyetujui atau menolak pembayaran.

\- \*\*Dashboard Admin\*\* — Pengelolaan pengguna, paket, ruangan, booking, dan pembayaran.



\## Teknologi



| Komponen | Teknologi |

|---|---|

| Mobile | Flutter \& Dart |

| Backend API | Go, Rust, Python (FastAPI) |

| Admin Panel | Laravel \& Filament |

| Database | MariaDB |

| Infrastruktur | Docker \& Docker Compose |



\## Struktur Project



```text

studio-self-photo/

├── mobile/               # Aplikasi Flutter

├── backend/

│   ├── go/               # Backend API utama

│   ├── rust/             # Layanan Rust

│   └── fastapi/          # Layanan Python

├── laravel-admin/        # Dashboard admin

├── nginx/                # Konfigurasi web server

├── php/                  # Konfigurasi PHP

└── compose.yaml          # Konfigurasi Docker Compose

```



\## Menjalankan Project



\*\*Persyaratan:\*\* Flutter SDK, Docker Desktop, dan Git.



Clone repository:



```bash

git clone https://github.com/rtamaa/studio-self-photo.git

cd studio-self-photo

```



Menjalankan aplikasi Flutter:



```bash

cd mobile

flutter pub get

flutter run

```



Layanan backend dan admin memerlukan konfigurasi environment serta database sebelum dijalankan menggunakan Docker Compose.



\## Status Pengembangan



\*\*In Development\*\*



Fitur reservasi, pembayaran transfer manual, verifikasi admin, dan sinkronisasi status pemesanan telah diimplementasikan serta diuji secara lokal. Pengembangan dan penyempurnaan sistem masih berlanjut.



\## Developer



\*\*Septiara Pratama\*\*  

Teknik Informatika — Universitas Esa Unggul



GitHub: \[@rtamaa](https://github.com/rtamaa)



\---



\*Developed for academic and learning purposes.\*


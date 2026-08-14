# URL Block Checker (Internal Tool)

Website internal sederhana untuk mengecek apakah sebuah URL terindikasi **BLOCKED**,
**NOT_BLOCKED**, atau **UNKNOWN**, berdasarkan internal blacklist, VirusTotal
(opsional), dan pengecekan HTTP reachability.

## Tech Stack

- **Backend:** Python + FastAPI (dipilih karena validasi input otomatis via Pydantic,
  dokumentasi API otomatis di `/docs` yang memudahkan testing tanpa frontend, dan
  sintaks yang mirip Flask sehingga tetap mudah dipahami Data Analyst).
- **Frontend:** HTML + CSS + JavaScript murni (tanpa framework), di-serve langsung
  oleh FastAPI — tidak perlu build tool/Node.js terpisah.
- **Database:** SQLite (file lokal, tanpa perlu install database server).
- **External API:** VirusTotal v3 (opsional, jalan otomatis jika API key diisi).

## Struktur Folder

```
project/
├── backend/
│   ├── main.py           # Entry point aplikasi + semua endpoint
│   ├── database.py       # Semua fungsi akses SQLite
│   ├── url_checker.py    # Normalisasi URL, validasi, proteksi SSRF
│   └── external_api.py   # Integrasi VirusTotal
├── frontend/
│   ├── index.html
│   ├── style.css
│   └── script.js
├── database/
│   ├── init_db.py        # Script buat tabel + isi data blacklist contoh
│   ├── blacklist_seed.csv
│   └── app.db             # (dibuat otomatis setelah init_db.py dijalankan)
├── tests/
│   └── test_url_checker.py
├── .env.example
├── requirements.txt
└── README.md
```

## Setup dari Nol (Windows + VS Code)

### 1. Install Python
Download dari https://www.python.org/downloads/ (centang "Add Python to PATH" saat install).
Cek instalasi:
```
python --version
```

### 2. Install VS Code
Download dari https://code.visualstudio.com/

### 3. Install extension VS Code
Buka VS Code → Extensions (Ctrl+Shift+X) → install:
- Python (Microsoft)
- Pylance

### 4. Buka folder project di VS Code
Extract/copy folder `project` ini, lalu buka via `File > Open Folder`.

### 5. Buat virtual environment
Buka terminal di VS Code (`` Ctrl+` ``):
```
python -m venv venv
```

### 6. Aktivasi virtual environment
```
venv\Scripts\activate
```
Jika berhasil, prompt terminal akan diawali `(venv)`.

### 7. Install dependencies
```
pip install -r requirements.txt
```

### 8. Siapkan file .env
```
copy .env.example .env
```
(Boleh dikosongkan dulu — VirusTotal opsional. Isi `VIRUSTOTAL_API_KEY` nanti jika mau.)

### 9. Inisialisasi database + data blacklist contoh
```
python database\init_db.py
```

### 10. Jalankan aplikasi
```
uvicorn backend.main:app --reload
```

### 11. Buka di browser
```
http://127.0.0.1:8000
```
Dokumentasi API otomatis (berguna untuk testing backend): `http://127.0.0.1:8000/docs`

## Menjalankan Test
```
pytest
```

## Logic Penentuan Status

1. **Cek internal blacklist** (berdasarkan domain) → jika ketemu, **BLOCKED**
   (blacklist internal = keputusan perusahaan sendiri, prioritas tertinggi,
   walaupun reputasi global URL tersebut "aman").
2. Jika tidak ada di blacklist → **cek VirusTotal** (jika API key ada) →
   jika malicious/suspicious, **BLOCKED**.
3. Jika tidak ada indikasi malicious → **cek HTTP reachability**:
   - Response sukses (< 400) → **NOT_BLOCKED**
   - Response error (4xx/5xx) → **UNKNOWN** (bisa jadi block page firewall, bisa error biasa)
   - Timeout / DNS error / connection refused → **UNKNOWN**
     (PENTING: "tidak bisa diakses" ≠ "diblokir". Website yang down atau
     domain yang salah ketik akan menghasilkan UNKNOWN, bukan BLOCKED.)

## Keamanan (SSRF Protection)

Backend memvalidasi bahwa URL yang di-request TIDAK mengarah ke:
`localhost`, `127.0.0.1`, `0.0.0.0`, rentang IP private (`10.0.0.0/8`,
`172.16.0.0/12`, `192.168.0.0/16`), loopback, link-local, dan reserved IP —
baik saat domain langsung berupa IP, maupun setelah domain di-resolve DNS.
Ini mencegah tool ini disalahgunakan untuk mengakses jaringan internal
perusahaan (SSRF attack). Lihat `backend/url_checker.py::is_private_or_internal`.

## Menambah Blacklist Perusahaan Sendiri

Edit `database/blacklist_seed.csv` lalu jalankan ulang `python database/init_db.py`,
atau gunakan endpoint admin setelah aplikasi jalan:
```
POST /api/admin/blacklist   { "url": "...", "reason": "...", "source": "..." }
GET  /api/admin/blacklist
DELETE /api/admin/blacklist/{domain}
```
⚠️ Endpoint admin ini belum ada authentication — jangan expose ke internet
tanpa menambahkan login (lihat roadmap Phase 6 di bawah).

## Roadmap Pengembangan

| Phase | Fitur | Status di project ini |
|---|---|---|
| 1 | Basic URL checker | ✅ Selesai |
| 2 | Internal blacklist | ✅ Selesai |
| 3 | External reputation API (VirusTotal) | ✅ Selesai |
| 4 | History/logging + endpoint `/api/history` | ✅ Selesai (backend), tabel di frontend bisa ditambahkan menyusul |
| 5 | Admin blacklist (CRUD) | ✅ Endpoint selesai, UI admin bisa ditambahkan menyusul |
| 6 | Authentication | ⏳ Belum — tambahkan sebelum deploy ke luar jaringan internal |
| 7 | Deployment | Lihat panduan Docker di bawah |

## Deployment (opsi termudah: Docker)

Buat `Dockerfile` di root project:
```dockerfile
FROM python:3.12-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .
RUN python database/init_db.py
EXPOSE 8000
CMD ["uvicorn", "backend.main:app", "--host", "0.0.0.0", "--port", "8000"]
```
Build & run:
```
docker build -t url-block-checker .
docker run -p 8000:8000 --env-file .env url-block-checker
```
Setelah image jadi, bisa dijalankan di server internal perusahaan, atau di-push
ke Render/Railway/Cloud Run (semuanya mendukung deploy langsung dari Dockerfile).

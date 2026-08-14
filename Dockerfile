# Dockerfile untuk deploy ke Railway (atau platform Docker manapun)

FROM python:3.12-slim

WORKDIR /app

# Copy requirements dulu supaya Docker bisa cache layer install (build jadi lebih cepat
# kalau nanti cuma kode yang berubah, tidak perlu install ulang semua library)
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy semua source code project
COPY . .

# Siapkan database + data blacklist contoh saat image dibuat
RUN python database/init_db.py

# Railway otomatis kasih tahu port lewat environment variable $PORT.
# Default 8000 dipakai kalau dijalankan di luar Railway (misalnya lokal via Docker).
ENV PORT=8000
EXPOSE 8000

# Pakai shell form supaya variable $PORT ke-expand oleh shell
CMD uvicorn backend.main:app --host 0.0.0.0 --port ${PORT}

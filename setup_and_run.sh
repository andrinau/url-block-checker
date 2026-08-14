#!/bin/bash
# Script ini otomatis dijalankan Replit setiap kali klik tombol "Run".
# Install dependencies, siapkan database, lalu jalankan server.

echo "Installing dependencies..."
pip install -q -r requirements.txt

echo "Menyiapkan database..."
python database/init_db.py

echo "Menjalankan server..."
# host 0.0.0.0 dan port 8080 WAJIB untuk Replit (bukan 127.0.0.1:8000)
uvicorn backend.main:app --host 0.0.0.0 --port 8080

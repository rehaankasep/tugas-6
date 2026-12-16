#!/usr/bin/env bash
set -euo pipefail

pola='(ghp_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{22,}|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----)'
status=0
git grep -nIE -e "$pola" || status=$?

case $status in
  0)
    echo "GAGAL: ditemukan rahasia pada berkas ter-track"
    exit 1
    ;;
  1)
    echo "Tidak ditemukan pola rahasia pada berkas ter-track"
    ;;
  *)
    echo "Pemindaian gagal"
    exit 2
    ;;
esac

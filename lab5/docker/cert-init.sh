#!/usr/bin/env bash
set -euo pipefail

if [[ -s /certs/ca.crt && -s /certs/server.crt && -s /certs/server.key ]]; then
  openssl verify -CAfile /certs/ca.crt /certs/server.crt
  exit 0
fi

rm -f /certs/ca.crt /certs/ca.key /certs/server.crt /certs/server.csr /certs/server.key

openssl genrsa -out /certs/ca.key 4096
openssl req -x509 -new -sha256 -days 3650 \
  -key /certs/ca.key \
  -subj "/CN=Planetarium Lab5 Root CA" \
  -out /certs/ca.crt

openssl genrsa -out /certs/server.key 2048
openssl req -new -sha256 \
  -key /certs/server.key \
  -subj "/CN=localhost" \
  -out /certs/server.csr

cat >/tmp/server.ext <<'EOF'
subjectAltName=DNS:localhost,DNS:planetarium-lab5-db,IP:127.0.0.1
extendedKeyUsage=serverAuth
keyUsage=digitalSignature,keyEncipherment
EOF

openssl x509 -req -sha256 -days 825 \
  -in /certs/server.csr \
  -CA /certs/ca.crt \
  -CAkey /certs/ca.key \
  -CAcreateserial \
  -extfile /tmp/server.ext \
  -out /certs/server.crt

openssl verify -CAfile /certs/ca.crt /certs/server.crt
rm -f /certs/ca.key /certs/ca.srl /certs/server.csr /tmp/server.ext
chown 999:999 /certs/ca.crt /certs/server.crt /certs/server.key
chmod 0644 /certs/ca.crt /certs/server.crt
chmod 0600 /certs/server.key

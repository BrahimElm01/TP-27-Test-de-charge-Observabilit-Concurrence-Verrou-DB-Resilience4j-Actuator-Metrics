#!/usr/bin/env bash
# Fichier de commandes rapides pour le TP 27
# Usage: source commands.sh ou copier-coller les commandes

# ============================================
# PRÉREQUIS - Vérification des services
# ============================================
echo "=== Vérification des services ==="
curl -s http://localhost:8082/actuator/health | jq .
curl -s http://localhost:8081/actuator/health | jq .
curl -s http://localhost:8083/actuator/health | jq .
curl -s http://localhost:8084/actuator/health | jq .

# ============================================
# PARTIE A - Préparer le terrain
# ============================================
echo ""
echo "=== Partie A - Création du livre de test ==="
# Créer un livre avec stock 10
curl -X POST http://localhost:8081/api/books \
  -H "Content-Type: application/json" \
  -d '{"title":"TP-Concurrency","author":"Demo","stock":10}'

echo ""
echo "=== Récupérer l'ID du livre ==="
curl -s http://localhost:8081/api/books | jq .

# ============================================
# PARTIE B - Sanity check
# ============================================
# Remplacer BOOK_ID par l'ID réel
# BOOK_ID=1
# curl -X POST http://localhost:8081/api/books/$BOOK_ID/borrow

# ============================================
# PARTIE C - Test de charge
# ============================================
# Remplacer BOOK_ID par l'ID réel
# chmod +x loadtest.sh
# ./loadtest.sh BOOK_ID 50

# ============================================
# PARTIE E - Vérifier stock final
# ============================================
echo ""
echo "=== Vérification du stock final ==="
curl -s http://localhost:8081/api/books | jq .

# ============================================
# PARTIE F - Test de fallback
# ============================================
# docker compose stop pricing-service
# Créer un nouveau livre
# curl -X POST http://localhost:8081/api/books \
#   -H "Content-Type: application/json" \
#   -d '{"title":"TP-Fallback","author":"Demo","stock":10}'
# ./loadtest.sh ID_FALLBACK 30
# docker compose start pricing-service

# ============================================
# PARTIE G - Métriques Actuator
# ============================================
echo ""
echo "=== Liste des métriques disponibles ==="
curl -s http://localhost:8081/actuator/metrics | jq .names

echo ""
echo "=== Métriques Resilience4j ==="
curl -s http://localhost:8081/actuator/metrics | jq '.names[] | select(contains("resilience"))'


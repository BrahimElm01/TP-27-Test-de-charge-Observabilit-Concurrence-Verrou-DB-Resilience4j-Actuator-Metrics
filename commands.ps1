# Fichier de commandes rapides pour le TP 27 (PowerShell)
# Usage: . .\commands.ps1 ou copier-coller les commandes

# ============================================
# PRÉREQUIS - Vérification des services
# ============================================
Write-Host "=== Vérification des services ===" -ForegroundColor Cyan
Invoke-RestMethod http://localhost:8082/actuator/health | ConvertTo-Json
Invoke-RestMethod http://localhost:8081/actuator/health | ConvertTo-Json
Invoke-RestMethod http://localhost:8083/actuator/health | ConvertTo-Json
Invoke-RestMethod http://localhost:8084/actuator/health | ConvertTo-Json

# ============================================
# PARTIE A - Préparer le terrain
# ============================================
Write-Host "`n=== Partie A - Création du livre de test ===" -ForegroundColor Cyan
$body = @{
    title = "TP-Concurrency"
    author = "Demo"
    stock = 10
} | ConvertTo-Json

Invoke-RestMethod -Uri "http://localhost:8081/api/books" `
    -Method POST `
    -ContentType "application/json" `
    -Body $body | ConvertTo-Json

Write-Host "`n=== Récupérer l'ID du livre ===" -ForegroundColor Cyan
Invoke-RestMethod http://localhost:8081/api/books | ConvertTo-Json

# ============================================
# PARTIE B - Sanity check
# ============================================
# Remplacer $BookId par l'ID réel
# $BookId = 1
# Invoke-RestMethod -Uri "http://localhost:8081/api/books/$BookId/borrow" -Method POST

# ============================================
# PARTIE C - Test de charge
# ============================================
# Remplacer $BookId par l'ID réel
# .\loadtest.ps1 -BookId $BookId -Requests 50

# ============================================
# PARTIE E - Vérifier stock final
# ============================================
Write-Host "`n=== Vérification du stock final ===" -ForegroundColor Cyan
Invoke-RestMethod http://localhost:8081/api/books | ConvertTo-Json

# ============================================
# PARTIE F - Test de fallback
# ============================================
# docker compose stop pricing-service
# $fallbackBody = @{
#     title = "TP-Fallback"
#     author = "Demo"
#     stock = 10
# } | ConvertTo-Json
# Invoke-RestMethod -Uri "http://localhost:8081/api/books" -Method POST -ContentType "application/json" -Body $fallbackBody
# .\loadtest.ps1 -BookId $FallbackId -Requests 30
# docker compose start pricing-service

# ============================================
# PARTIE G - Métriques Actuator
# ============================================
Write-Host "`n=== Liste des métriques disponibles ===" -ForegroundColor Cyan
$metrics = Invoke-RestMethod http://localhost:8081/actuator/metrics
$metrics.names | ConvertTo-Json

Write-Host "`n=== Métriques Resilience4j ===" -ForegroundColor Cyan
$metrics.names | Where-Object { $_ -like "*resilience*" } | ConvertTo-Json


# TP 27 : Test de charge & Observabilité

## Objectifs
- Vérifier que le verrou DB empêche le stock de devenir négatif sous charge concurrente
- Tester la résilience avec Resilience4j (fallback quand pricing-service est down)
- Observer les métriques Actuator (Retry + CircuitBreaker)

## Prérequis

### 1. Démarrer le stack Docker
```bash
docker compose up -d --build
```

### 2. Vérifier que tous les services sont UP
```bash
curl -s http://localhost:8082/actuator/health
curl -s http://localhost:8081/actuator/health
curl -s http://localhost:8083/actuator/health
curl -s http://localhost:8084/actuator/health
```

**Checkpoint** : Chaque commande doit renvoyer `"status":"UP"`.

---

## Partie A — Préparer le terrain (données de test)

### Étape A1 — Créer un livre avec stock connu
```bash
curl -X POST http://localhost:8081/api/books \
  -H "Content-Type: application/json" \
  -d '{"title":"TP-Concurrency","author":"Demo","stock":10}'
```

**Résultat attendu** : HTTP 201 + JSON du livre (avec id).

### Étape A2 — Récupérer l'ID du livre
```bash
curl -s http://localhost:8081/api/books
```

Repérer l'`id` du livre "TP-Concurrency". Dans la suite, on note : `BOOK_ID = ...`

---

## Partie B — Étape "sanity check" : 1 emprunt simple

### Étape B1 — Tester borrow une fois (sans concurrence)
```bash
curl -X POST http://localhost:8081/api/books/BOOK_ID/borrow
```

**Attendu** :
- Réponse 200 avec un JSON du type
- `stockLeft` décrémenté
- `price > 0` (si pricing-service est up)

---

## Partie C — Test de charge : 50 emprunts en parallèle (Bash)

### Étape C1 — Rendre le script exécutable
```bash
chmod +x loadtest.sh
```

### Étape C2 — Lancer le test
Remplacer `BOOK_ID` :
```bash
./loadtest.sh BOOK_ID 50
```

**Résultats attendus** :
Si stock initial = 10 et requests = 50 :
- Success (200) ≈ 10
- Conflict (409) ≈ 40
- Other ≈ 0

**Remarque** :
- 200 = emprunt réussi
- 409 = plus d'exemplaires (comportement correct)
- Other = problème (service down, mauvais ID, healthcheck KO, etc.)

---

## Partie D — Test de charge Windows (PowerShell)

### Étape D1 — Exécuter le script
```powershell
.\loadtest.ps1 -BookId BOOK_ID -Requests 50
```

---

## Partie E — Vérifier "Stock jamais négatif" (preuve de verrou DB)

### Étape E1 — Lire l'état du stock final
```bash
curl -s http://localhost:8081/api/books
```

**Attendu** :
- le livre TP-Concurrency a `stock = 0`
- jamais `stock < 0`

**Pourquoi ça marche ?**
Parce que `findByIdForUpdate()` met un verrou MySQL sur la ligne du livre pendant `@Transactional`.

---

## Partie F — Résilience en charge : pricing down → fallback

### Étape F1 — Stop pricing-service
```bash
docker compose stop pricing-service
```

**Checkpoint** :
```bash
curl -s http://localhost:8082/actuator/health
```
Cela peut échouer (normal : service stop).

### Étape F2 — Créer un nouveau livre avec stock 10
```bash
curl -X POST http://localhost:8081/api/books \
  -H "Content-Type: application/json" \
  -d '{"title":"TP-Fallback","author":"Demo","stock":10}'
```

Récupérer l'ID :
```bash
curl -s http://localhost:8081/api/books
```

### Étape F3 — Relancer le test de charge (30 requêtes)
```bash
./loadtest.sh ID_FALLBACK 30
```

**Attendu** :
- succès ≈ 10
- conflits ≈ 20
- dans les succès, `price` doit être `0.0` (fallback)

### Étape F4 — Relancer pricing-service
```bash
docker compose start pricing-service
```

---

## Partie G — Observabilité : Actuator Metrics (Retry + CircuitBreaker)

### Étape G1 — Exposer /actuator/metrics dans book-service

Dans `book-service/src/main/resources/application.yml`, ajouter :

```yaml
management:
  endpoints:
    web:
      exposure:
        include: "health,info,metrics"
  metrics:
    export:
      prometheus:
        enabled: true
```

**Rebuild + restart stack** :
```bash
docker compose up -d --build
```

**Checkpoint** :
```bash
curl -s http://localhost:8081/actuator/metrics
```

Attendu : liste de métriques.

### Étape G2 — Trouver les métriques Resilience4j

**Linux/Mac** :
```bash
curl -s http://localhost:8081/actuator/metrics | grep -i resilience
```

**Windows PowerShell** :
```powershell
(Invoke-RestMethod http://localhost:8081/actuator/metrics).names | Select-String -Pattern "resilience"
```

### Étape G3 — Interpréter (simple)

Pendant que pricing est down et que tu lances loadtest, tu dois observer :
- augmentation des métriques retry (tentatives)
- circuit breaker qui refuse des appels (OPEN) après un seuil

**Astuce pédagogique** :
Activer logs Resilience4j dans `application.yml` :
```yaml
logging:
  level:
    io.github.resilience4j: INFO
```

Puis :
```bash
docker compose logs -f book-service-1
```

Tu verras souvent les transitions (OPEN/HALF_OPEN/CLOSED).

---

## Travail demandé

### Captures / preuves :
1. Résultat `./loadtest.sh BOOK_ID 50` (succès/conflits)
2. `curl /api/books` montrant stock final = 0
3. Test fallback : pricing stop + loadtest + preuve `price=0.0`
4. `/actuator/metrics` montrant la présence de métriques resilience

### Conclusion (5 lignes)
Expliquer :
1. Pourquoi le verrou DB est nécessaire en multi-instances
2. Le rôle du circuit breaker et du fallback

---

## Notes importantes

### Configuration nécessaire dans book-service

Assurez-vous que votre `book-service` a :
1. **Verrou DB** : Utilisation de `findByIdForUpdate()` dans le repository
2. **Resilience4j** : CircuitBreaker et Retry configurés pour les appels à pricing-service
3. **Fallback** : Méthode de fallback qui retourne `price = 0.0` quand pricing-service est down
4. **Actuator** : Endpoints `/actuator/metrics` exposés

### Exemple de configuration application.yml

Voir le fichier `application.yml.example` pour un exemple complet.


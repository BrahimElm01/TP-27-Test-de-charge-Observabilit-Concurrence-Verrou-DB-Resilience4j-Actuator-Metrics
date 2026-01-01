# Conclusion du TP 27

## Résultats attendus et explications

### 1. Pourquoi le verrou DB est nécessaire en multi-instances

En environnement multi-instances (3 instances de book-service sur les ports 8081, 8083, 8084), plusieurs requêtes d'emprunt peuvent arriver simultanément sur le même livre. Sans verrou DB :

- **Race condition** : Deux transactions peuvent lire le même stock (ex: 5), puis chacune décrémente et sauvegarde, résultant en un stock incorrect (4 au lieu de 3).
- **Stock négatif** : Si le stock est à 1, deux requêtes concurrentes peuvent toutes deux réussir, créant un stock de -1.

**Solution** : `findByIdForUpdate()` avec `@Transactional` :
- Met un verrou exclusif (SELECT FOR UPDATE) sur la ligne du livre
- Bloque les autres transactions jusqu'à la fin de la transaction courante
- Garantit que le stock ne peut jamais devenir négatif
- Assure la cohérence des données même sous charge concurrente

### 2. Le rôle du Circuit Breaker et du Fallback

**Circuit Breaker** :
- Surveille les appels à pricing-service
- Après un seuil d'échecs (ex: 50% sur 10 appels), passe en état OPEN
- Bloque temporairement les appels pour éviter de surcharger le service down
- Permet une récupération automatique (passe en HALF_OPEN puis CLOSED si le service revient)

**Fallback** :
- Méthode de secours exécutée quand le Circuit Breaker est OPEN ou quand une exception survient
- Dans notre cas, retourne `price = 0.0` quand pricing-service est indisponible
- Permet à book-service de continuer à fonctionner même si pricing-service est down
- Améliore la résilience et l'expérience utilisateur

**Résultat observé** : Même avec pricing-service arrêté, les emprunts continuent avec `price = 0.0`, démontrant la résilience du système.

### 3. Observabilité avec Actuator Metrics

Les métriques Resilience4j exposées via `/actuator/metrics` permettent de :
- Observer le nombre de tentatives (retry)
- Suivre l'état du Circuit Breaker (CLOSED/OPEN/HALF_OPEN)
- Mesurer les taux d'échec et de succès
- Diagnostiquer les problèmes de performance et de résilience

---

## Preuves à fournir

1. ✅ Capture du résultat `./loadtest.sh BOOK_ID 50` montrant ~10 succès et ~40 conflits
2. ✅ Capture de `curl /api/books` montrant stock final = 0 (jamais négatif)
3. ✅ Capture du test fallback : pricing stop + loadtest + JSON montrant `price=0.0`
4. ✅ Capture de `/actuator/metrics` montrant les métriques resilience4j disponibles


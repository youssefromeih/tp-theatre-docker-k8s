# TP Théâtre — Docker et Kubernetes

## Objectif

Containeriser l'application de théâtre sans embarquer les outils de build dans les images finales, puis la déployer sur Kubernetes avec haute disponibilité, configuration externalisée et secrets séparés des fichiers YAML.

## Partie Docker

### Lancement

```powershell
docker compose up -d --build
```

### Récupérer l'URL du frontend

```powershell
docker compose ps frontend
```

Ouvrir le port affiché, par exemple :

```text
http://127.0.0.1:XXXXX
```

### Vérifications

```powershell
docker compose ps
```

Le résultat attendu est :

- `db` en `healthy`
- `backend` en `healthy`
- `frontend` démarré avec un port exposé localement

### Choix techniques Docker

- Le backend Spring Boot est construit avec une image Maven, puis exécuté dans une image finale JRE uniquement.
- Le frontend React est construit avec Node, puis servi par Nginx dans l'image finale.
- Les outils de build Maven, Node et npm ne sont donc pas présents dans les images finales.
- PostgreSQL est initialisé avec `architecture_bdd_utf8.sql`.
- Le frontend expose uniquement l'interface web ; le backend et PostgreSQL restent sur le réseau Docker interne.
- Les mots de passe Docker sont générés automatiquement dans un volume non versionné.

## Partie Kubernetes

### 1. Construire les images locales

```powershell
docker build -t theatre-backend:tp .\backend
docker build -t theatre-frontend:tp .\frontend
```

### 2. Créer le namespace

```powershell
kubectl apply -f .\k8s\00-namespace.yaml
```

### 3. Créer le Secret Kubernetes

Les secrets ne sont pas écrits dans les fichiers YAML.

```powershell
kubectl -n theatre create secret generic theatre-db-secret `
  --from-literal=postgres-password="theatre-k8s-password-change-me" `
  --from-literal=jwt-secret="theatre-jwt-secret-change-me-123456789"
```

Si le secret existe déjà :

```powershell
kubectl -n theatre delete secret theatre-db-secret
kubectl -n theatre create secret generic theatre-db-secret `
  --from-literal=postgres-password="theatre-k8s-password-change-me" `
  --from-literal=jwt-secret="theatre-jwt-secret-change-me-123456789"
```

### 4. Déployer

```powershell
kubectl apply -f .\k8s\01-configmaps.yaml
kubectl apply -f .\k8s\02-postgres.yaml
kubectl apply -f .\k8s\03-backend.yaml
kubectl apply -f .\k8s\04-frontend.yaml
```

### 5. Vérifier

```powershell
kubectl -n theatre get pods
kubectl -n theatre get svc
```

Résultat attendu :

- PostgreSQL : `ClusterIP`
- Backend : `ClusterIP`
- Frontend : `NodePort` sur le port `30081`
- Backend : 2 replicas

### 6. Accès navigateur

```text
http://127.0.0.1:30081
```

### 7. Test haute disponibilité backend

```powershell
kubectl -n theatre rollout restart deployment/theatre-backend
kubectl -n theatre get pods -w
```

Pendant le redémarrage, le frontend doit rester accessible car le backend est déployé avec 2 replicas et une stratégie RollingUpdate `maxUnavailable: 0`.

### 8. Test redémarrage automatique si `/health` ne répond plus

La sonde Kubernetes est configurée sur :

```text
/health
```

Si le backend ne répond plus à cette route, la `livenessProbe` redémarre automatiquement le conteneur.

## Texte pour le compte rendu

La partie Docker utilise des builds multi-stage. Le backend est compilé dans une image Maven puis exécuté dans une image JRE, tandis que le frontend est compilé avec Node puis servi par Nginx. Les images finales ne contiennent donc pas les outils de build. La base PostgreSQL est initialisée automatiquement avec le script SQL fourni et les services backend et base de données ne sont pas exposés directement à l'extérieur.

La partie Kubernetes respecte les contraintes de production : le backend tourne avec deux replicas, la configuration est externalisée dans un ConfigMap, les credentials sont stockés dans un Secret, le backend et PostgreSQL sont exposés uniquement en ClusterIP, et seul le frontend est accessible depuis le navigateur via un NodePort. Une livenessProbe vérifie `/health` afin que Kubernetes redémarre automatiquement le backend s'il ne répond plus.

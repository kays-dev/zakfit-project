# Démo ZakFit

Vidéo : https://youtu.be/AuURyPqe2uM (7 min) · compte de démo : kayla.stanford@zakfit.app / ZakFit2026!

| Chapitre | Minutage | Ce qu'on montre |
| --- | --- | --- |
| 1. Lancement | 00:00 | Ouverture de l'app, écran de connexion |
| 2. Inscription | 00:04 | Création du compte, erreurs de saisie du mot de passe |
| 3. Profil en 4 étapes | 01:07 | Naissance et taille, poids, activité, objectif |
| 4. Accueil | 01:40 | Premier écran après l'inscription |
| 5. Profil | 01:44 | Modifier ses informations |
| 6. Objectifs | 02:02 | Objectif calorique automatique, puis manuel, macros |
| 7. Mot de passe | 02:27 | Erreurs (mots de passe différents), puis changement réussi |
| 8. Suppression du compte | 04:27 | Confirmation, puis retour à la connexion |
| 9. Connexion | 04:41 | Compte de démo : identifiants invalides, puis connexion |
| 10. Rechercher un aliment | 06:16 | Menu « + », recherche en direct |
| 11. Ajouter une séance | 06:28 | Choix du sport, date, durée, calories, confirmation |

## Documentation de l'API (Swagger)

- Sans lancer l'API : [ouvrir `api/openapi.yaml` dans Swagger Editor](https://editor.swagger.io/?url=https://raw.githubusercontent.com/kays-dev/zakfit-project/develop/api/openapi.yaml).
- API lancée : Swagger UI sur http://localhost:8080/docs, avec « Try it out » pour appeler chaque route.

## Vérifier la sécurité de l'API

Avec l'API lancée sur les données de démo (voir le [README](../README.md#lancer-le-projet)). Les mêmes appels se font dans Swagger UI (http://localhost:8080/docs) : bouton « Authorize » pour le jeton, puis « Try it out ».

```bash
# 1. Sans jeton : refusé
curl -i http://localhost:8080/main/me
# HTTP/1.1 401 Unauthorized
# {"error":true,"reason":"Session expirée ou invalide. Reconnecte-toi."}

# 2. Jeton invalide : refusé
curl -i http://localhost:8080/main/me -H "Authorization: Bearer abc"
# HTTP/1.1 401 Unauthorized

# 3. Connexion, puis le même appel avec le jeton : accepté
TOKEN=$(curl -s -X POST http://localhost:8080/main/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"kayla.stanford@zakfit.app","password":"ZakFit2026!"}' \
  | python3 -c "import sys, json; print(json.load(sys.stdin)['token'])")
curl -i http://localhost:8080/main/me -H "Authorization: Bearer $TOKEN"
# HTTP/1.1 200 OK
# {"firstName":"Kayla", … } (jamais le mot de passe)
```

# BaaraLink Mobile — Application Flutter

> Mise en relation Emploi & Services au Mali · client du backend Django de ce dépôt.

Application Android / iOS (et Web pour l'aperçu) pour **clients** et **prestataires** :
trouver un artisan, publier une mission, postuler, retenir un candidat, noter, suivre ses paiements.

## Démarrage

Prérequis : **Flutter 3.35 ou plus récent** (Dart ≥ 3.9) — testé avec Flutter 3.50.1.

```bash
cd mobile
flutter pub get
flutter run                                         # émulateur Android → http://10.0.2.2:8000
flutter run --dart-define=API_URL=https://api.baaralink.ml   # autre backend
```

| Cible | URL de l'API par défaut |
|---|---|
| Émulateur Android | `http://10.0.2.2:8000` (la machine hôte) |
| iOS / Web / desktop | `http://localhost:8000` |
| Toute cible | `--dart-define=API_URL=...` |

En **debug**, Android autorise le HTTP simple vers le backend local
(`android/app/src/debug/AndroidManifest.xml`). Les builds **release** exigent HTTPS.

**Connexion en développement** : avec `DEBUG=True`, le backend n'envoie pas de SMS ;
il écrit le code dans ses logs (`[DEV OTP] +223… → Code: 123456`).

Aperçu Web (sans CDN Google) :

```bash
flutter build web --no-web-resources-cdn --dart-define=API_URL=http://localhost:8000
```
Ajouter alors l'origine du serveur Web à `CORS_ALLOWED_ORIGINS` côté Django.

## Tests

```bash
flutter analyze
flutter test
```

Les tests couvrent l'analyse des réponses JSON réelles du backend (décimaux en chaînes,
catégories liste/détail, pagination DRF), la normalisation des numéros `+223`, le formatage
FCFA et le rendu des composants principaux (clair et sombre).

## Architecture

```
lib/
├── main.dart                 # thème, localisation fr, ProviderScope
├── app/
│   ├── router.dart           # go_router + redirections (session, onboarding)
│   └── shell.dart            # barre d'onglets, libellés selon le rôle
├── core/
│   ├── config.dart           # URL de l'API (--dart-define), constantes Mali
│   ├── format.dart           # FCFA, dates relatives, téléphone
│   └── api/                  # client Dio + refresh JWT, erreurs, stockage sécurisé
├── data/
│   ├── models.dart           # modèles alignés sur les sérialiseurs Django
│   └── repositories.dart     # un dépôt par app Django (auth, profiles, jobs…)
├── state/providers.dart      # Riverpod : session, données, préférences
├── ui/
│   ├── theme.dart            # design system « Sahel moderne » (clair + sombre)
│   └── widgets.dart          # composants : cartes, avatars, états vides/erreur…
└── features/                 # écrans
    ├── onboarding.dart · auth.dart (téléphone + OTP)
    ├── home.dart             # accueil client / prestataire
    ├── explore.dart          # recherche prestataires & offres
    ├── provider_detail.dart  # fiche prestataire, portfolio, avis
    ├── jobs.dart             # missions, candidatures, publier, postuler, noter
    ├── notifications.dart · wallet.dart · profile.dart
```

## Endpoints utilisés

| Écran | Endpoint |
|---|---|
| Inscription / connexion | `POST /auth/register/`, `/auth/login/`, `…/verify/`, `/auth/token/refresh/`, `/auth/logout/` |
| Profil utilisateur | `GET·PATCH /auth/me/` |
| Prestataires | `GET /profiles/`, `/profiles/{id}/`, `/profiles/categories/` |
| Mon profil pro | `GET·PATCH /profiles/me/`, `POST /profiles/me/portfolio/` |
| Missions | `GET /jobs/?status=open`, `/jobs/my-jobs/`, `/jobs/assigned/`, `/jobs/{id}/`, `POST /jobs/` |
| Candidatures | `POST /jobs/{id}/apply/`, `PATCH …/applications/{appId}/accept|reject/` |
| Cycle de mission | `PATCH /jobs/{id}/complete/`, `/jobs/{id}/cancel/` |
| Avis | `GET·POST /reviews/` |
| Notifications | `GET /notifications/`, `PATCH /{id}/read/`, `/read-all/` |
| Portefeuille | `GET /payments/` |

## Design

Direction **« Sahel moderne »** : terracotta (#E2622B) sur fond sable, cartes « nuit »
(#1E1A38) avec halo et motif géométrique inspiré du bogolan, titres en **Fraunces**,
interface en **Plus Jakarta Sans** (via `google_fonts`). Mode sombre complet.

## Non couvert (absent du backend)

- **Messagerie** : pas de modèle de conversation côté Django. Les fiches proposent
  l'appel et WhatsApp quand le numéro est connu.
- **Solde et retrait** du portefeuille : pas d'endpoint. Le solde affiché est calculé
  à partir de `GET /payments/`.
- **Packs / abonnements** et **notifications push** (FCM non branché).

## Note technique

Flutter ≥ 3.47 déprécie `package:flutter/material.dart` au profit du paquet `material_ui`.
Ce dernier duplique `ThemeData`, `TextTheme`… : il est incompatible avec `google_fonts`,
`go_router` et `cached_network_image`, qui utilisent encore `flutter/material`.
L'app reste donc sur `flutter/material.dart` (fonctionnel, compatible avec les versions
antérieures), avec un `// ignore: deprecated_member_use` ciblé sur chaque import.

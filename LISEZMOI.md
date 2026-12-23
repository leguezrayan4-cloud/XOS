# XOS — App iOS, compilée par GitHub (sans Mac)

Ce dossier contient le code SwiftUI de XOS et un pipeline **GitHub Actions**
qui compile l'app sur un Mac prêté par GitHub, gratuitement. Tu n'as pas
besoin d'un Mac pour obtenir un fichier d'app installable.

## Étape 1 — Mettre le projet sur GitHub

1. Va sur https://github.com et connecte-toi (ou crée un compte, gratuit).
2. Clique sur **New repository**. Nom : `xos`. Laisse-le **Public** (les
   minutes macOS sont gratuites en illimité sur les dépôts publics).
   Ne coche aucune case d'initialisation. Clique **Create repository**.
3. Sur la page du dépôt vide, clique **uploading an existing file**.
4. Dézippe le fichier que je t'ai donné sur ton téléphone ou ton PC, puis
   glisse-dépose **tout le contenu du dossier `XOS/`** (pas le dossier
   lui-même, ce qu'il y a dedans) dans la zone d'upload. Inclue le dossier
   caché `.github/`.
5. Clique **Commit changes**.

## Étape 2 — Laisser GitHub compiler

1. Va dans l'onglet **Actions** de ton dépôt.
2. Le workflow **Build IPA non signé** démarre automatiquement après l'upload.
   S'il ne démarre pas, clique dessus puis **Run workflow**.
3. Attends 3 à 6 minutes. Une coche verte ✅ signifie que ça a compilé.
4. Une fois le build terminé, va dans la section **Releases** à droite de
   ton dépôt et télécharge directement `XOS.ipa`.

## Étape 3 — Installer l'app sur ton iPhone, sans Mac

Ce `.ipa` n'est **pas signé** : il prouve que le code compile, mais il ne
s'installera pas tel quel sur un iPhone (Apple exige une signature).
Pour l'installer gratuitement sans Mac, utilise **AltStore** :

1. Sur un **PC Windows** (ou un Mac si tu en trouves un, même pas le tien),
   installe **AltServer** : https://altstore.io
2. Branche ton iPhone en USB, ouvre AltServer, connecte-toi avec un
   identifiant Apple **gratuit** (pas besoin du programme développeur payant).
3. Installe l'app **AltStore** sur ton iPhone depuis AltServer.
4. Sur ton iPhone, va dans **Réglages > Général > VPN et gestion de
   l'appareil**, et fais confiance à ton identifiant Apple.
5. Ouvre **AltStore** sur ton iPhone, onglet **My Apps**, bouton **+**,
   choisis le fichier `XOS.ipa` (ou refais-le signer avec
   AltServer si besoin, le logiciel s'en charge).

⚠️ Avec un identifiant Apple gratuit, l'app doit être **réinstallée tous les
7 jours** (limite imposée par Apple). AltStore peut le faire automatiquement
si ton iPhone est sur le même Wi-Fi que le PC avec AltServer, de temps en
temps. C'est la contrainte du sideloading gratuit, pas quelque chose qu'on
peut éviter sans payer le programme développeur Apple (99 $/an), qui lève
cette limite à 1 an.

## Ce que je n'ai pas pu faire
- Je n'ai ni Mac ni compte Apple ici, donc je n'ai **pas compilé ni testé**
  ce pipeline moi-même. La première exécution peut révéler un réglage à
  ajuster (nom du simulateur, version d'Xcode disponible sur le runner).
- Si le build échoue, copie-moi le message d'erreur affiché dans l'onglet
  **Actions**, et je corrige.

# XOS — App iOS (SwiftUI)

## Ce qu'il te faut
- Un Mac avec **Xcode 15 ou plus récent** (gratuit sur l'App Store)
- Ton iPhone, branché en USB ou sur le même réseau
- Un identifiant Apple (gratuit) pour installer l'app sur ton iPhone

## Installation
1. Ouvre Xcode → **File > New > Project** → **iOS > App**.
2. Nom du produit : `XOS`. Interface : **SwiftUI**. Langage : **Swift**. Enregistre-le.
3. Supprime les fichiers créés par défaut (`ContentView.swift`, `XOSApp.swift` s'il existe).
4. Glisse les dossiers `XOSApp.swift`, `Models/`, `Views/`, `Helpers/` de ce projet dans le projet Xcode (coche « Copy items if needed »).
5. Dans **Signing & Capabilities**, choisis ton identifiant Apple comme équipe.
6. Choisis ton iPhone en haut, puis **Run** (▶).
7. Sur l'iPhone : Réglages > Général > VPN et gestion de l'appareil > fais confiance à ton profil.

## Limites à connaître
- Une app iOS ne remplace pas le système : les gestes du **bord supérieur** et le centre de contrôle restent ceux d'iOS. Le geste « haut vers bas » et le centre de contrôle de XOS fonctionnent **à l'intérieur de l'app**.
- Le code est stocké dans `UserDefaults` pour le prototype. Avant une diffusion, il faudra le passer au **Keychain**.
- L'anneau 3D du multitâche est une approximation. L'accélération près des bords n'est pas encore faite.
- Le code n'a pas été compilé ni testé sur appareil : il faudra peut-être ajuster quelques détails à la première exécution.

# L'karne

**L'karne** est le carnet de crédit des boutiques en Mauritanie.
Le boutiquier y note ce que ses clients achètent à crédit (dettes) et ce qu'ils remboursent (paiements), à la place du cahier en papier. Les montants sont en ouguiyas (MRU) et l'interface est en français.

Tout reste sur l'iPhone : pas de serveur, pas de compte, pas de connexion Internet nécessaire.

## Fonctionnalités

- **Accueil** : ce qu'on vous doit au total, ce que vous avez récupéré ce mois-ci, le nombre de clients et les 5 plus gros débiteurs.
- **Clients** : liste triée par nom avec le solde de chacun (rouge s'il doit, vert sinon), recherche par nom ou téléphone, ajout et suppression par glissement.
- **Fiche client** : grand solde, boutons **+ Dette** et **− Paiement**, historique daté du plus récent au plus ancien.
- **Ajout d'une dette ou d'un paiement** : montant, note facultative (« pain + lait »), date.
- **Rappel** : envoi d'un message au client par WhatsApp, SMS… via la feuille de partage :
  « Salam Ahmed, votre solde à la boutique est de 2 350 MRU. Merci ! »

## Technique

- SwiftUI + SwiftData, iOS 18 minimum, iPhone uniquement
- Aucune dépendance externe
- Projet Xcode généré par [XcodeGen](https://github.com/yonaskolb/XcodeGen) à partir de `project.yml`

```
Lkarne/
├── LkarneApp.swift          Point d'entrée et conteneur SwiftData
├── Models/                  Client, Mouvement, format MRU, données d'exemple
├── Views/                   Accueil, liste et fiche client, feuilles d'ajout
└── Assets.xcassets          Icône et couleur d'accent
```

## Lancer le projet

1. Installer Xcode (16 ou plus récent) et XcodeGen :
   ```bash
   brew install xcodegen
   ```
2. Générer le projet Xcode puis l'ouvrir :
   ```bash
   xcodegen generate
   open Lkarne.xcodeproj
   ```
3. Choisir un simulateur iPhone (ou votre iPhone branché) et appuyer sur ▶︎ (⌘R).

Pour l'installer sur votre iPhone : dans la cible **Lkarne › Signing & Capabilities**, choisissez votre équipe (un identifiant Apple gratuit suffit), branchez l'iPhone, activez le **mode développeur** (Réglages › Confidentialité et sécurité) puis lancez.

> Le fichier `Lkarne.xcodeproj` n'est pas versionné : relancez `xcodegen generate` après chaque modification de `project.yml` ou ajout de fichier.

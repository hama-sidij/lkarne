# L'karne

**L'karne** est le carnet de crédit des boutiques en Mauritanie.
Le boutiquier y note ce que ses clients achètent à crédit (dettes) et ce qu'ils remboursent (paiements), à la place du cahier en papier. Les montants sont en ouguiyas (MRU) et l'interface existe en **français** et en **arabe** (écriture de droite à gauche).

Tout reste sur l'iPhone : pas de serveur, pas de compte, pas de connexion Internet nécessaire.

## Fonctionnalités

- **Accueil** : grande carte « On vous doit », clients à relancer, ce que vous avez récupéré ce mois-ci, nombre de clients, les 5 plus gros débiteurs et l'activité récente.
- **Clients** : liste triée par nom avec avatar et solde (rouge s'il doit, vert sinon), résumé des débiteurs, recherche par nom ou téléphone, ajout et suppression par glissement.
- **Fiche client** : grand solde coloré, boutons **Dette** et **Paiement**, boutons **Appeler** et **WhatsApp**, historique regroupé par jour.
- **Ajout d'une dette ou d'un paiement** : grand montant, montants rapides (+100, +500, +1 000…), suggestions de note (Pain, Lait, Riz… ou Bankily, Masrvi, Sedad pour les paiements), date.
- **Activité** : toutes les dettes et tous les paiements jour par jour, avec les totaux du jour et un filtre.
- **Langue** : bouton 🌐 sur l'accueil pour choisir Français, العربية ou la langue du téléphone ; le changement est immédiat.
- **Rappel** : message au client par WhatsApp (conversation ouverte directement) ou par la feuille de partage :
  « Salam Ahmed, votre solde à la boutique est de 2 350 MRU. Merci ! »

## Technique

- SwiftUI + SwiftData, iOS 18 minimum, iPhone uniquement
- Aucune dépendance externe
- Projet Xcode généré par [XcodeGen](https://github.com/yonaskolb/XcodeGen) à partir de `project.yml`

```
Lkarne/
├── LkarneApp.swift          Point d'entrée et conteneur SwiftData
├── Models/                  Client, Mouvement, format MRU, langue, données d'exemple
├── Localizable.xcstrings    Traductions français → arabe
├── Views/                   Accueil, Clients, Activité, fiche client, feuilles d'ajout, composants
└── Assets.xcassets          Icône et couleur d'accent
Outils/GenererIcone.swift    Dessine l'icône de l'app (carnet + pièce au croissant et à l'étoile)
```

En mode Debug, lancer l'app avec l'argument `-exemples` la remplit de clients fictifs si elle est vide (pratique pour tester le design).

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

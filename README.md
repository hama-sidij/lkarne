# L'karne

**L'karne** est le carnet de crédit des boutiques en Mauritanie.
Le boutiquier y note ce que ses clients achètent à crédit (dettes) et ce qu'ils remboursent (paiements), à la place du cahier en papier. Les montants sont en ouguiyas (MRU) et l'interface existe en **français** et en **arabe** (écriture de droite à gauche).

Tout reste sur l'iPhone : pas de serveur, pas de compte, pas de connexion Internet nécessaire.

![L'karne : accueil, clients et activité](docs/apercu.png)

![L'karne en français et en arabe](docs/apercu-arabe.png)

## Fonctionnalités

- **Accueil** : grande carte « On vous doit », deux gros boutons **Nouvelle dette** et **Paiement reçu** (on choisit le client puis le montant, sans chercher sa fiche), clients à relancer, ce que vous avez récupéré ce mois-ci, nombre de clients, les 5 plus gros débiteurs et l'activité récente.
- **Clients** : liste triée par nom avec avatar et solde (rouge s'il doit, vert sinon), résumé des débiteurs, recherche par nom ou téléphone, ajout, modification (bouton « Modifier » de la fiche) et suppression avec confirmation.
- **Fiche client** : grand solde coloré, boutons **Dette** et **Paiement**, boutons **Appeler** et **WhatsApp**, historique regroupé par jour.
- **Ajout d'une dette ou d'un paiement** : grand montant, montants rapides (+100, +500, +1 000…), suggestions de note (Pain, Lait, Riz… ou Bankily, Masrvi, Sedad pour les paiements), date.
- **Activité** : toutes les dettes et tous les paiements jour par jour, avec les totaux du jour et un filtre.
- **Compte** : numéro de téléphone (+222) et code secret à 4 chiffres demandé à chaque ouverture, déverrouillage par Face ID. Après 5 codes faux, le pavé se bloque (30 s, puis 1 min, 5 min, 15 min, 1 h), même si on ferme l'app. Dans le sélecteur d'apps, seul le logo apparaît. Le code est gardé chiffré (empreinte SHA-256) dans le trousseau du téléphone ; tout reste sur l'appareil. Vérification du numéro par SMS prévue avec la version Android et la synchronisation (serveur nécessaire).
- **Bienvenue** : au premier lancement, choix de la langue et du nom de la boutique.
- **Relevé PDF par client** : bouton « Relevé » de la fiche, tableau daté avec le solde ligne par ligne, à envoyer sur WhatsApp.
- **Réglages** : nom et téléphone de la boutique (affichés sur les PDF), langue (Français, العربية ou celle du téléphone, changement immédiat).
- **Sauvegarde** : « Envoyer une copie » part en deux fichiers (WhatsApp, e-mail…) : un rapport PDF à lire et le fichier `.lkarne` qui garde tout. Toucher ce fichier l'ouvre dans L'karne et propose la restauration sur un autre téléphone, rappel sur l'accueil après 7 jours sans sauvegarde.
- **Dettes payées** : les paiements remboursent d'abord les plus anciennes dettes ; chaque dette est marquée « Payé » ou « Reste … », bouton « Tout payé » pour solder le compte.
- **Plafond de crédit** : montant maximum par client ; jauge sur la fiche, alerte avant de dépasser, badge orange dans la liste et sur l'accueil.
- **Fournisseurs** : second carnet (onglet Clients → Fournisseurs) pour noter les achats à crédit chez les grossistes et ce qu'on leur rembourse ; total dû affiché sur l'accueil.
- **Exports** : tableau Excel (CSV) de toutes les opérations et rapport PDF de tous les clients.
- **Rappel** : message au client par WhatsApp (conversation ouverte directement) ou par la feuille de partage :
  « Salam Ahmed, votre solde à la boutique est de 2 350 MRU. Merci ! »

## Technique

- SwiftUI + SwiftData, iOS 18 minimum, iPhone uniquement
- Aucune dépendance externe
- Projet Xcode généré par [XcodeGen](https://github.com/yonaskolb/XcodeGen) à partir de `project.yml`

```
Lkarne/
├── LkarneApp.swift          Point d'entrée et conteneur SwiftData
├── Models/                  Client, Mouvement, format MRU, langue, boutique, sauvegarde, export CSV, données d'exemple
├── Localizable.xcstrings    Traductions français → arabe
├── Views/                   Accueil, Clients, Activité, fiche client, feuilles d'ajout, composants
└── Assets.xcassets          Icône et couleur d'accent
Outils/GenererIcone.swift    Dessine l'icône de l'app (carnet + pièce au croissant et à l'étoile)
```

En mode Debug, lancer l'app avec l'argument `-exemples` la remplit de clients fictifs si elle est vide (pratique pour tester le design).

## Format de sauvegarde

Le fichier `Lkarne-sauvegarde-AAAA-MM-JJ.lkarne` (type `com.hamasidi.lkarne.carnet`, déclaré par l'app) est du JSON simple (dates ISO 8601), pensé pour être relu par la future version Android :

```json
{
  "format": "lkarne-sauvegarde",
  "version": 1,
  "dateExport": "2026-12-10T12:32:00Z",
  "boutique": "Boutique Salem",
  "clients": [
    {
      "id": "UUID",
      "nom": "Ahmed Salem",
      "telephone": "22 45 67 89",
      "dateCreation": "2026-11-28T09:00:00Z",
      "plafond": 2500,
      "fournisseur": false,
      "mouvements": [
        { "id": "UUID", "type": "dette", "montant": 2350, "note": "Huile + sucre + thé", "date": "2026-12-09T03:36:00Z" },
        { "id": "UUID", "type": "paiement", "montant": 1000, "note": "", "date": "2026-12-08T03:36:00Z" }
      ]
    }
  ]
}
```

`plafond` (0 = pas de limite) et `fournisseur` sont facultatifs (absents dans les anciennes sauvegardes). Pour un fournisseur, `dette` est un achat à crédit chez lui. `type` vaut `dette` ou `paiement` ; le solde d'un client = somme des dettes − somme des paiements. La restauration remplace tout le carnet.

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

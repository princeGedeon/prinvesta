# Guide d’utilisation

## Nouveautés de la version 0.2.3

- profils **Personnel** et **Entreprise** uniquement, avec des catégories adaptées ;
- identité et **logo** du profil, repris dans les rapports PDF ;
- **pièces et justificatifs** joints au journal, aux fiches et aux planifications ;
- exports **PDF, Excel et CSV** avec période et devise au choix, sans instantané caché ;
- affichage **Grand écran / TV** qui agrandit ensemble textes, boutons et icônes ;
- thème **Pro** par défaut (les palettes Afro et personnalisées restent disponibles) ;
- aide contextuelle avec exemples pour le budget, les comptes, le journal et les
  engagements.

## Choisir Personnel ou Entreprise

Lors de la création d’un profil, choisissez **Personnel** ou **Entreprise**.
Il n’existe pas de profil Association distinct.

**Personnel** conserve les catégories de la vie quotidienne, les revenus, les
dons, les charges fixes, les projets, les dettes, les prêts et l’épargne.

**Entreprise** propose notamment :

- **Recettes de l’entreprise** : ventes de produits, prestations de services,
  règlements clients, subventions et aides, autres recettes ;
- **Équipe et personnel** : salaires et indemnités, prestataires et honoraires,
  remboursements de frais, charges sociales, formation ;
- **Fonctionnement** : loyer et locaux, électricité et eau, téléphone et
  internet, assurances, fournitures, frais bancaires ;
- **Activité et projets** : achats fournisseurs, sous-traitance, projets et
  chantiers, marketing et communication, déplacements professionnels, matériel
  et équipement, impôts et taxes payés, autres dépenses.

Les charges fixes, les dettes et emprunts, les créances, les réserves et les
projets restent disponibles. Les paiements au personnel sont suivis comme des
**dépenses classées**, avec bénéficiaire et justificatif éventuel. Prinvesta
n’est ni un logiciel de paie, ni un logiciel comptable certifié : les rapports
sont des états de suivi et de trésorerie, pas des comptes annuels légaux ni des
déclarations fiscales.

### Passer d’un contexte à l’autre

Dans **Paramètres → Identité et usage du profil → Modifier l’identité / le
contexte**, vous pouvez préciser le nom, l’identifiant légal ou fiscal et les
coordonnées. Un changement de contexte demande une confirmation : les
catégories du contexte précédent sont archivées, pas supprimées. Les
opérations, comptes, dettes, projets, pièces et l’historique restent intacts.
Vérifiez ensuite les catégories et les règles de dons.

### Identité et logo

**Paramètres → Identité et usage du profil → Importer mon logo** accepte une
image PNG ou JPEG de 2 Mo maximum. Le logo est redimensionné et stocké dans le
profil chiffré. Il apparaît dans la barre latérale et dans l’en-tête des
rapports PDF lorsque l’option est cochée. Le retrait du logo demande une
confirmation et ne modifie pas les fichiers déjà exportés.

## Comprendre : budget, compte, journal, planification

![Budget, compte, journal et planification : quatre rôles différents](assets/differences-budget-compte-journal.svg)

| Outil | Question à laquelle il répond | Exemple | À ne pas confondre avec |
| --- | --- | --- | --- |
| **Budget mensuel** | Combien prévoir pour ce mois ? | Prévoir 50 000 FCFA de courses ; après 20 000 FCFA notés, le reste prévu est 30 000 FCFA. | Un compte bancaire ou une somme bloquée. Pour une entreprise : prévoir 1 000 EUR de frais de personnel ne verse aucun salaire. |
| **Comptes** | Où se trouve réellement l’argent ? | Banque : 1 200 EUR ; caisse : 50 000 FCFA. Chaque compte garde sa devise. | Un objectif ou un budget. Un virement entre deux de vos comptes n’est pas une dépense supplémentaire. |
| **Journal** | Que s’est-il réellement passé ? | Un fournisseur est payé 250 EUR, avec facture jointe : c’est une dépense datée. | Une prévision. Ajouter un justificatif ne crée pas de paiement. |
| **Planification** | Quand faut-il agir ? | Loyer mensuel le 5, avec rappel. En mode automatique, l’écriture due est créée ; aucun paiement bancaire n’est exécuté. | Un budget. Une fiche peut décrire une charge récurrente, mais le paiement réel est suivi dans le journal. |

Le **reste à répartir** compare les revenus attendus aux budgets prévus : ce
n’est pas le solde bancaire. Chaque mois conserve ses propres budgets.

### Aide intégrée

Les explications détaillées et les exemples sont accessibles dans
l’application :

- bouton **?** en haut de l’interface ;
- **clic droit** sur une entrée de menu (ordinateur) ;
- **appui long** sur une entrée de menu (tactile et ordinateur) ;
- survol prolongé (15 secondes) d’une entrée de menu pour afficher l’infobulle.

Le panneau d’aide permet de comparer Budget, Comptes, Journal, Planification,
Charges fixes, Dettes, Prêts, Épargne, Pièces et Exports.

## Pièces et justificatifs

Ouvrez **Plus → Pièces et justificatifs** (ou l’action **Joindre une facture,
un reçu ou un fichier** dans le formulaire d’une opération).

- Formats acceptés : tous les fichiers locaux, conservés comme données et
  jamais exécutés par Prinvesta.
- Limites : **5 Mo par fichier** et **20 Mo par profil**.
- Classement : titre, type (facture, reçu, personnel / paie, contrat, autre),
  référence, bénéficiaire ou mots-clés, date et élément associé.
- Un fichier peut être relié à une **opération**, une **fiche** (charge,
  dette, prêt, projet) ou une **planification**, ou rester archivé sans lien.
- La recherche retrouve une pièce par titre, référence, bénéficiaire, type,
  nom de fichier ou élément associé. Le filtre par mois est disponible.
- **Exporter le fichier** enregistre une copie locale **non chiffrée**.
- Supprimer une pièce demande une confirmation ; l’opération financière et les
  sauvegardes déjà exportées restent intactes.

Les pièces sont chiffrées avec le profil et incluses dans la sauvegarde
complète `.prinvesta` et les sauvegardes automatiques avant remise à zéro.
Elles ne sont **pas** incluses dans les rapports PDF, Excel ou CSV ; le journal
exporté mentionne seulement leurs références.

## Exports PDF, Excel et CSV

Dans **Plus → Importer et exporter**, chaque bouton d’export ouvre un dialogue
**Personnaliser l’export** :

1. choisissez la **période** : mois sélectionné, tout le journal / tous les mois,
   ou période personnalisée avec date de début et de fin ;
2. choisissez la **devise du rapport** : FCFA (XOF), euro (EUR) ou dollar (USD) ;
3. pour PDF et Excel, décidez d’inclure ou non le journal détaillé ;
4. pour le PDF, décidez d’inclure ou non votre logo ;
5. confirmez pour enregistrer le fichier.

Une période inversée est refusée. Les montants de la période sont filtrés
exactement entre les dates choisies ; les soldes de comptes sont calculés à la
date de clôture et conservent l’historique antérieur. Les totaux sont convertis
dans la devise demandée avec les **taux enregistrés dans les paramètres**, pas
des cours historiques. Les montants EUR/USD sont exportés en unités lisibles
(152,45 et non 15245).

Chaque rapport contient l’identité du profil (nom, type, identifiant et
coordonnées s’ils sont renseignés). Le PDF reprend le logo choisi. Les rapports
précisent qu’il s’agit d’un suivi de trésorerie non certifié, sans paie légale
ni déclaration fiscale.

### Rapport ou sauvegarde complète ?

- **PDF** : document lisible à partager, avec logo et synthèse.
- **Excel (XLSX)** : feuilles Rapport, Par catégorie, Comptes à la clôture,
  Budgets et éventuellement Journal. Les nouveaux exports sont des **rapports
  lisibles** : ils ne contiennent plus d’instantané technique caché et ne sont
  pas réimportables pour restaurer le profil.
- **CSV** : journal détaillé de la période, avec montant original, devise
  originale, montant converti et devise d’export.
- **Sauvegarde chiffrée `.prinvesta`** : profil complet, pièces et logo
  compris, protégé par le mot de passe du profil. C’est le seul format à
  utiliser pour restaurer intégralement Prinvesta.

Les anciens classeurs d’import `Gestion_Financiere.xlsm` et les anciens exports
XLSX complets contenant un instantané restent reconnus à l’import. Les rapports
PDF, Excel et CSV sont en clair : conservez-les dans un dossier privé. Les
feuilles Excel ne servent pas à synchroniser deux appareils.

## Apparence et affichage

Dans **Paramètres → Apparence → Personnaliser l’apparence** :

- choisissez Système, Clair ou Sombre ;
- le thème **Pro** (ardoise, bleu discret, fond gris doux) est le choix par
  défaut des nouvelles préférences ;
- essayez les cinq palettes Afro : Indigo, Terre, Forêt, Savane et Océan ;
- Tech, Déo et Personnalisé restent disponibles ;
- Personnalisé permet de modifier la couleur principale, la couleur secondaire
  et le fond. Le logo utilise les deux premières couleurs ;
- les changements sont appliqués immédiatement et enregistrés sur l’appareil.

La section **Motifs et ambiance** propose Sans motif (par défaut), Tissage,
Végétal, Géométrique, Cœurs, Carrés et Rectangles. L’intensité est réglable ; le
motif reste discret derrière le contenu et dans la zone du logo. Toutes les
combinaisons sont accessibles à tout le monde, sans imposer de style selon le
genre. Les couleurs et les motifs se choisissent indépendamment.

Les fonds personnalisés se choisissent parmi Lin, Sauge, Brume, Rose doux et
Nuage. Les accents trop peu contrastés sont ajustés pour rester lisibles ; le
bleu n’est pas imposé aux badges, aux alertes ou au logo.

Un choix déjà enregistré n’est pas remplacé par les nouveaux réglages par
défaut.

### Grand écran et TV

Le réglage **Paramètres → Apparence → Taille de l’interface** propose :

- **Automatique** : agrandit progressivement l’interface sur les grands écrans
  de bureau (à partir de 1 800 px logiques, jusqu’à ×2 sur les très grands
  écrans) ; les mobiles restent à taille standard ;
- **Standard** : taille normale ;
- **Grand** : interface agrandie ×1,25 ;
- **Grand écran / TV** : agrandissement d’au moins ×1,5, davantage sur les
  écrans très larges.

Le texte, les boutons, les icônes, les formulaires et les dialogues sont
agrandis ensemble dans le même repère, ce qui évite les contrastes de tailles
entre les éléments. Le bouton **Disposition du menu** reste disponible pour
retrouver une sidebar ou passer en barre du haut.

Le switch **Simple / Avancé** est disponible en haut de l’interface sur mobile
et ordinateur. Il change les outils visibles, jamais les données enregistrées.

## Supprimer, désactiver ou remettre à zéro

Les suppressions d’opérations, de fiches et de pièces, ainsi que la
désactivation des planifications et l’archivage des catégories, demandent deux
étapes : lire les conséquences, puis cocher une reconnaissance et saisir le mot
demandé. Annuler à l’une des étapes ne modifie rien. Désactiver conserve
l’historique et permet une réactivation. Supprimer une opération, une fiche ou
une planification détache ses pièces au lieu de les effacer.

**Paramètres → Apparence → Rétablir l’apparence** rétablit uniquement le thème,
les motifs, les couleurs et la navigation. Les finances restent intactes.

**Paramètres → Sauvegarde et remise à zéro** permet de repartir de zéro dans
le profil ouvert, après les confirmations et la saisie de `RÉINITIALISER` (ou
du mot demandé à l’écran) :

- une sauvegarde locale chiffrée est créée avant tout remplacement ; si sa
  création échoue, les données ne sont pas remplacées ;
- opérations, budgets, projets, planifications, comptes, pièces et catégories
  personnalisés sont remplacés par un suivi vierge avec les catégories standard
  du contexte et trois comptes à zéro ; les rappels et automatismes sont coupés ;
- le profil, son mot de passe, l’identité, le logo, l’apparence et les autres
  profils restent intacts ;
- le chemin de la sauvegarde est affiché après la remise à zéro. Le mot de
  passe du profil reste nécessaire pour la restaurer.

Exportez aussi une copie hors de l’appareil. Une remise à zéro n’est pas un
effacement sécurisé : les sauvegardes existantes sont conservées. Elle n’annule
aucun paiement bancaire.

## Programmer une échéance

1. Ouvrez **Planification → Nouvelle planification**.
2. Choisissez la rubrique, le compte, le montant et la date.
3. Sélectionnez une seule échéance ou une récurrence mensuelle, avec une date
   de fin si nécessaire.
4. Choisissez le traitement :
   - **Manuel** : utilisez **Comptabiliser** lorsque l’opération a réellement eu
     lieu. Elle est alors ajoutée au journal.
   - **Automatique** : l’échéance arrivée à terme est ajoutée au journal lors
     d’une synchronisation. Android peut aussi synchroniser en arrière-plan
     si cette option est activée. Sur ordinateur, le rattrapage se fait à
     l’ouverture ou à la reprise.
   - **Notification seulement** : l’échéance n’est jamais ajoutée
     automatiquement au journal.

**Comptabiliser ne réalise aucun paiement bancaire.** L’identifiant de chaque
échéance évite de créer deux fois la même opération. Une récurrence mensuelle
constitue une nouvelle échéance chaque mois ; ce n’est pas une relance de la
même échéance impayée.

## Réception des notifications

Activez les notifications dans **Paramètres → Rappels privés** et autorisez-les
dans les réglages du système. Le bouton de test permet de vérifier leur
réception. Le test ne garantit pas l’exécution d’un futur rappel en arrière-plan.

- **Android et macOS** : notifications locales programmées. Les réglages de
  batterie, les permissions ou le mode Concentration peuvent les retarder ou
  les masquer.
- **Windows et Linux** : les échéances sont consultables dans l’application ;
  les notifications système programmées ne sont pas implémentées.
- Il n’existe actuellement **pas de relance quotidienne automatique jusqu’au
  règlement**. Une échéance non traitée reste visible dans son mois de
  planification. Les rappels de fiches compatibles peuvent être reportés de
  24 heures depuis le centre de rappels.
- La programmation actuelle des planifications couvre jusqu’à quatre mois et
  un nombre limité de notifications. Rouvrez régulièrement l’application pour
  actualiser cet horizon.

Si vous souhaitez confirmer vous-même qu’un paiement est bien effectué,
préférez **Manuel** ou **Notification seulement** au mode Automatique.

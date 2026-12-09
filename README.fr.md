# Cellule robotisée tournage + fraisage — Webots R2025a

*English version: [README.md](README.md)*

![Cellule mixte : Haas VF-1, Haas ST-20, UR12e sur rail Rollon CTU](docs/mixed_cell.jpg)

Un robot UR12e monté sur un rail linéaire Rollon CTU (7e axe) alimente deux machines Haas : un tour ST-20 et un centre
d'usinage vertical VF-1. Il prend des bruts Ø50 × 90 mm dans une caisse, les tourne sur le ST-20, les transporte le
long du rail, les fraise sur la VF-1 (étau SCHUNK KSP3 à mors en V) et dépose les pièces finies dans une seconde
caisse.

**Animation 3D interactive (sans installation) :** <https://nicolasbrochen.github.io/turning-milling-cell-webots/>

Cette cellule est née comme « cellule mixte » de
[turning-cell-webots](https://github.com/NicolasBrochen/turning-cell-webots) ; ce dépôt ne contient que ce dont elle a
besoin, pour être cloné et lancé seul.

## Lancer dans Webots

```bash
webots worlds/mixed_cell.wbt
```

Touches (cliquer d'abord dans la vue 3D) : **E** arrêt d'urgence (bascule), **R** réarmement, **P** entrée de
l'opérateur, **S** arrêt en fin de cycle.

Vérification sans affichage (mode rapide, sans rendu ; code de sortie 1 en cas de collision) :

```bash
END=400 tools/sim_check_mixed.sh                 # Webots Windows depuis WSL, sinon Linux
WEBOTS_MODE=linux END=400 tools/sim_check_mixed.sh
```

## Cycle

1. **Démarrage, une seule fois :** mesure de longueur sur l'OTS Renishaw de chaque outil du cycle de la VF-1 (T1 fraise
   2 tailles, T5 foret à pointer, T10 foret).
2. **Caisses** (arrêt du rail devant la VF-1) : rangement de la pièce fraisée, prise d'un brut.
3. **Rail vers le ST-20 :** le bras se replie en posture de transport à chaque déplacement du chariot (profil en S à
   jerk limité, 1,5 m/s, 3 m/s²).
4. **ST-20 :** déchargement de la pièce tournée (pince 2), chargement du brut (pince 1), mise en place dans le mandrin
   sous contrôle d'effort, cycle de tournage.
5. **Rail vers la VF-1 :** déchargement de la pièce fraisée (pince 3, patins intérieurs de la pince 1), chargement de
   la pièce tournée (pince 2) dans l'étau ; palpage, méplat et perçage transversal, soufflage.
6. Retour aux caisses.

Double pince SCHUNK EGK 40 sur équerre coudée à 90°, doigts étagés sur la pince 1, capteur d'effort 6 axes émulé. Des
scrutateurs laser SICK microScan3 ralentissent puis arrêtent le robot quand l'opérateur entre dans la zone des caisses.

## Résultats mesurés

Chiffres issus de mes propres exécutions de ce dépôt après copie (2026-12-09) :

| Vérification | Résultat |
|---|---|
| `tools/sim_check_mixed.sh`, 400 s simulées | 3 pièces, temps de cycle établi **87,8 s**, 0 collision physique |
| `tools/check_mixed_collisions.py` (rejeu hors ligne de chaque job robot) | 0 paire en collision, 0 erreur d'IK, 10 paires à moins de 15 mm |
| `tools/gen_mixed_cell.py` | régénère `worlds/mixed_cell.wbt` et `worlds/mixed_obstacles.json` à l'octet près |

## Implantation et logiciel

```
controllers/mixed_plc/mixed_layout.py   source unique de l'implantation (repère monde : x le long du rail, z vers le haut)
controllers/mixed_plc/                  automate de cellule (superviseur) : ordonnancement, tour, liaison VF-1, scrutateurs, statistiques
controllers/mixed_robot/                UR12e : IK analytique (ur12e_kin.py), jobs, pinces
controllers/mixed_rail/                 chariot Rollon CTU et chaîne porte-câbles
controllers/mixed_vf1/                  Haas VF-1 : portes, axes, changeur d'outils, palpeur, OTS, étau
controllers/cell_plc, ur_tending, ctu_demo, vf1_demo   modules repris de la cellule de tournage
controllers/sim_check, mixed_shots, animation_recorder  vérification sans affichage, images de contrôle, animation HTML5
tools/gen_mixed_cell.py                 génère le monde et les volumes de collision
tools/check_mixed_collisions.py         vérification hors ligne des collisions (uv run --no-project --with numpy ...)
tools/optimize_mixed_motion.py          réglage des mouvements
tools/build_site.sh                     construit site/ (animation HTML5 Webots) pour GitHub Pages
tools/*_to_meshes.py, *_to_proto.py     convertisseurs STEP fabricant -> maillages OBJ + PROTO (STEP non inclus)
```

PROTO réutilisables dans `protos/` : `HaasST20`, `HaasVF1`, `RollonCTU`, `UR12eCad`, `SchunkKSP3`, `RenishawOTS`,
`SickMicroScan3`, `RittalTS8`, `WermaKombiSign71`, `EuroBox600`, `URControlBox`, `URTeachPendant`, `GuardBay`.

## Simplifications

- Les pièces sont portées de façon cinématique une fois la prise confirmée ; le robot bouge avec ses vrais moteurs et
  les doigts serrent réellement la pièce (contact physique).
- Le capteur d'effort du poignet est émulé (Webots n'a pas de capteur 6 axes mesurant un torseur transmis par une
  liaison).
- Tournage et fraisage sont montrés, pas calculés (brut qui raccourcit, marques de fraisage symboliques).
- Les commentaires du code de `tools/` et de certains contrôleurs sont encore en partie en français.

## Crédits

Modèle CAO SCHUNK EGK 40-MB-M-B : © SCHUNK GmbH & Co. KG, diffusé par CADENAS sous licence CC BY-ND 4.0
(`protos/meshes/egk40/` : géométrie convertie en OBJ, sans modification).

Tour Haas ST-20 : maillages simplifiés dérivés du modèle 3D téléchargeable du constructeur (Haas Automation, Inc.,
haascnc.com ; le STEP d'origine n'est pas inclus). Haas et ST-20 sont des marques de Haas Automation, Inc. Projet
étudiant indépendant, sans affiliation ni approbation de Haas Automation ; retrait sur simple demande.

Centre d'usinage Haas VF-1 : mêmes conditions (maillages dérivés du modèle 3D téléchargeable du constructeur, STEP
d'origine non inclus ; VF-1 est une marque de Haas Automation, Inc.).

Modèles CAO SCHUNK KSP3-F 100-AS-PM (ID 1433684) et KSP3-F 160 (ID 1409350) : données CAO CADENAS GmbH, composant
SCHUNK SE & Co. KG, licence CC BY-ND 4.0 (`protos/meshes/schunk_ksp3/` : géométrie convertie en OBJ, sans modification).
Renishaw OMP40-2 / OTS : formes simplifiées dessinées pour ce projet d'après les cotes publiques, pas la CAO du fabricant.

Bras Universal Robots UR12e, coffret de commande et pendant, axe linéaire Rollon CTU, scrutateur laser de sécurité SICK
microScan3 Core I/O (MICS3-AAAZ..AZ1P..), armoire Rittal TS 8 8806.500, colonne lumineuse Werma KombiSIGN 71
(649.240.05) et bac Euro 600 x 400 x 220 : maillages convertis depuis les modèles STEP téléchargeables des fabricants
(re-tessellation, décimation, changement de repère ; originaux non inclus). Les conditions d'utilisation UR, celles de
CADENAS (Rittal TS 8, CC BY-ND 4.0) et la fiche TraceParts (Werma) sont copiées à côté des maillages dans
`protos/meshes/`. Le solide du bac Euro s'appelle « Rako Box 600x400x220 » dans son fichier STEP ; le fabricant n'est pas
confirmé. Le badge rouge de la façade de la VF-1 est un dessin stylisé généré par `tools/make_vf1_logo.py`, pas le logo
officiel. Les textures d'atelier, l'opérateur et l'extincteur viennent des projets Webots R2025a (Cyberbotics), chargés
par URL. Toutes les marques appartiennent à leurs propriétaires ; projet étudiant indépendant, sans lien avec eux ni
approbation ; retrait sur demande.

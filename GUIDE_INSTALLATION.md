# Guide d'installation pour les membres du groupe

Ce guide explique, étape par étape, comment installer le projet sur un PC Windows et réexécuter toute l'étude. Comptez environ 30 minutes, dont la plus grande partie en téléchargements et en calculs, sans rien à faire.

## Vous voulez seulement consulter les résultats ?

Aucune installation n'est nécessaire. Tout est déjà calculé dans le projet :

| Pour voir | Ouvrir |
| --- | --- |
| Le rapport final | `rapport/rapport.pdf` |
| L'étude Python complète, avec ses sorties | `notebooks/main_python.ipynb` (dans VS Code, ou directement sur GitHub) |
| La partie R | `notebooks/classical_R.html` (dans un navigateur) |
| Les tableaux et les figures | `outputs/tables/` et `outputs/figures/` |

La suite du guide ne sert que pour **réexécuter** le code sur votre machine.

## Ce qu'il faut avant de commencer

- Windows 10 ou 11, avec une connexion internet (pour télécharger les paquets).
- Environ 3 Go d'espace libre : 2,2 Go pour l'environnement Python, le reste pour les paquets R et le projet.
- Les droits pour installer des logiciels.

## Étape 1 : installer les logiciels

Ouvrez **PowerShell** (menu Démarrer, tapez « PowerShell ») et collez cette ligne :

```powershell
winget install Python.Python.3.11 RProject.R Microsoft.VCRedist.2015+.x64 Git.Git JohnMacFarlane.Pandoc
```

Elle installe :

| Logiciel | Pourquoi |
| --- | --- |
| Python 3.11 | Toutes les versions des paquets sont figées pour Python 3.11 : une autre version (3.12, 3.13) risque d'échouer. |
| R | Partie classique refaite en R (`classical_R.Rmd`). |
| Visual C++ Redistributable | Nécessaire à TensorFlow (LSTM/GRU). Sans lui, erreur de DLL à l'import. |
| Git | Pour récupérer le projet. |
| Pandoc | Nécessaire pour produire le rendu HTML du fichier R. |

Si vous avez déjà l'un de ces logiciels, winget le signale et passe au suivant.

**Fermez puis rouvrez PowerShell** après l'installation, pour que les nouvelles commandes soient reconnues. Vérifiez ensuite :

```powershell
py -3.11 --version
```

Le résultat doit être `Python 3.11.x`.

> Utilisez toujours `py -3.11` et non `python` : sous Windows, `python` ouvre parfois le Microsoft Store au lieu de lancer Python.

## Étape 2 : récupérer le projet

Placez-vous dans le dossier de votre choix (par exemple le Bureau), puis clonez le dépôt :

```powershell
cd $HOME\Desktop
git clone https://github.com/aziz28-dev/ts-project.git
cd ts-project
```

Si on vous a envoyé l'archive `ts-project.zip`, décompressez-la puis ouvrez PowerShell dans le dossier `ts-project` obtenu.

Le dossier peut être placé n'importe où, même dans un chemin long : le script d'installation s'adapte (voir le dépannage).

## Étape 3 : installer l'environnement

Depuis le dossier `ts-project` :

```powershell
py -3.11 install.py
```

Ce script fait tout seul :

1. il crée un environnement Python isolé, qui ne touche pas à vos autres projets ;
2. il installe les paquets Python aux versions exactes du projet (TensorFlow, statsmodels, arch, etc.) ;
3. il vérifie l'installation (`pip check`) et affiche les versions ;
4. il installe les paquets R.

Durée : de 5 à 10 minutes selon la connexion. L'installation est réussie quand la dernière ligne affiche :

```
Installation terminée. Environnement Python : ...
```

Si vous n'avez pas besoin de la partie R, utilisez `py -3.11 install.py --no-r`.

## Étape 4 : exécuter toute l'étude

```powershell
py -3.11 run_all.py
```

Le script exécute d'abord le notebook Python (environ 13 minutes), puis produit le rendu du fichier R (environ 1 min 30 s).

Pendant l'exécution :

- la console affiche `cellule N/83` au fur et à mesure ;
- vous pouvez ouvrir `notebooks/main_python.ipynb` dans VS Code pour voir les sorties apparaître cellule par cellule, **sans modifier ni enregistrer le fichier** pendant l'exécution ;
- la cellule 65 (grille LSTM/GRU) dure à elle seule environ 8 minutes, sans nouvelle sortie : c'est normal.

L'exécution est terminée quand la console affiche `Rmd rendu : notebooks/classical_R.html`.

Pour le notebook Python seul : `py -3.11 run_all.py --no-r`.

## Étape 5 : vérifier que vous obtenez les mêmes résultats

Si vous avez cloné le projet avec Git :

```powershell
git status
```

Les seuls tableaux modifiés doivent être `tab31`, `tab32`, `tab34` et `tab41` : ils contiennent des durées de calcul, qui changent d'une machine à l'autre. Les notebooks et `notebooks/classical_R.html` apparaissent aussi comme modifiés (heures et durées d'exécution). Tous les autres tableaux de `outputs/tables/` doivent être identiques. Si un autre tableau change, prévenez le groupe avant de modifier quoi que ce soit.

Pour retrouver la version du dépôt : `git checkout -- .`

## Travailler dans VS Code

1. Ouvrez le dossier `ts-project` dans VS Code (Fichier, puis Ouvrir le dossier).
2. Ouvrez `notebooks/main_python.ipynb`.
3. Cliquez sur **Sélectionner le noyau** (en haut à droite), puis choisissez l'environnement Python du projet. Son emplacement est écrit dans le fichier `.venv-path`, créé par `install.py`. Si VS Code ne le propose pas, choisissez « Entrer le chemin de l'interpréteur » et indiquez le fichier `Scripts\python.exe` de ce dossier.

## Exécuter la partie R dans RStudio

1. Double-cliquez sur `ts-project.Rproj` (à la racine) : RStudio s'ouvre sur le projet. Passez toujours par ce fichier, car c'est lui qui permet au code de retrouver `config.yaml` et les données, surtout dans une copie sans dossier `.git` (archive .zip).
2. Si les paquets R ne sont pas encore installés, tapez dans la console : `source("install_packages.R")` (environ 1 minute).
3. Dans l'onglet **Files**, ouvrez le script `notebooks/classical_R.R`. Il est découpé en sections (`# ---- nom ----`, liste dans le bouton **Outline**) :
   - **Ctrl+Alt+T** exécute la section où se trouve le curseur (dans l'ordre : chaque section utilise les précédentes) ;
   - **Ctrl+Maj+Entrée** (Source with Echo) exécute tout le script en affichant les résultats (environ 1 min 15 s). Le bouton **Source** seul n'affiche pas les résultats.

   Les résultats s'affichent dans la console et les graphes dans l'onglet **Plots**.
4. La même analyse existe en version commentée, `notebooks/classical_R.Rmd` (bouton **Knit** : produit `notebooks/classical_R.html`, environ 1 min 30 s).

Le fichier R relit les tableaux produits par le notebook Python (`outputs/tables/`). Ils sont déjà dans le projet : le fichier R s'exécute donc seul. Si vous réexécutez le notebook Python, faites-le **avant** le fichier R.

## Dépannage

| Problème | Cause et solution |
| --- | --- |
| `py` n'est pas reconnu, ou `python` ouvre le Microsoft Store | Python n'est pas installé ou PowerShell n'a pas été rouvert. Refaites l'étape 1, puis fermez et rouvrez PowerShell. |
| Message « Dossier du projet trop profond » pendant l'installation | Ce n'est pas une erreur. Le chemin du projet est trop long pour TensorFlow (limite Windows de 260 caractères) : l'environnement est créé dans `%USERPROFILE%\.venvs\ts-project`. Tout fonctionne normalement. |
| « Aucun emplacement assez court pour l'environnement » | Très rare. Activez les chemins longs de Windows (https://pip.pypa.io/warnings/enable-long-paths), puis relancez `py -3.11 install.py`. |
| pip échoue avec « THESE PACKAGES DO NOT MATCH THE HASHES » | Téléchargement corrompu, souvent après une coupure réseau. Le script réessaie automatiquement sans cache ; s'il échoue encore, relancez-le. |
| Erreur de DLL à l'import de TensorFlow | Le Visual C++ Redistributable manque : `winget install Microsoft.VCRedist.2015+.x64`, puis relancez. |
| « Rscript introuvable » | R n'est pas installé : `winget install RProject.R`. Le script trouve R dans `C:\Program Files\R` même s'il n'est pas dans le PATH. |
| « Pandoc introuvable » | `winget install JohnMacFarlane.Pandoc`, puis rouvrez PowerShell. |
| Le notebook utilise un autre environnement Python dans VS Code | Sélectionnez le bon noyau (voir « Travailler dans VS Code »). `run_all.py`, lui, utilise toujours le bon environnement. |
| Une version de Python autre que 3.11 est utilisée | Lancez explicitement `py -3.11 install.py`. Si un environnement a été créé avec une mauvaise version, supprimez son dossier (indiqué dans `.venv-path`) et relancez l'installation. |

## À ne pas faire

- Ne supprimez pas et ne retéléchargez pas les fichiers de `data/raw/`. Yahoo Finance recalcule les prix ajustés à chaque dividende : de nouvelles données changeraient tous les résultats. Le projet relit toujours ce cache.
- Ne modifiez pas `config.yaml` (dates, découpage, graine 42) : tous les résultats du rapport en dépendent.
- N'installez pas les paquets avec un simple `pip install` dans votre Python global : passez par `install.py`, qui installe les versions exactes du projet.

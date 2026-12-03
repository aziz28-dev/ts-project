# Les étapes bech t'executi lprojet 9odem lprof

## Nhar 9bal (la veille)

1. Lancilou mara kemla bech tetsaker elli kol chay ymchi :
   ```powershell
   cd $HOME\Desktop\ts-project
   py -3.11 run_all.py
   ```
   Lazem tkammel b `Rmd rendu : notebooks/classical_R.html`. Ba3dha raja3 kol chay kima kén b `git checkout -- .`
2. Ched PC mte3ek fil courant, w sakker les applis lo5rin : l'exécution te5ou 13 dk w testa3mel barcha CPU.
3. **Internet mouch lazem** : les données yetgraw mel cache `data/raw/`, ma yet3awdech yetala3hom men Yahoo.

## Nhar l'validation, 9odem lprof

### 1. Ouvri zouz fenêtres

- PowerShell fi dossier lprojet : `cd $HOME\Desktop\ts-project`
- VS Code fi nafs dossier : `code .`

### 2. Lanci l'exécution lkol (awel 7aja ta3malha)

```powershell
py -3.11 run_all.py
```

- Awel ster ywarri `Python du noyau Jupyter : ...\.venv\Scripts\python.exe` : ywarri lprof elli 9a3ed yesta3mel l'environnement mta3 lprojet.
- Ba3d tetla3 `cellule 1/83`, `cellule 2/83`... 7atta l 83.

### 3. Warrih l'exécution live

- Fi VS Code, ochel `notebooks/main_python.ipynb` : les sorties (tableaux, figures) yetla3o cellule b cellule.
- ⚠️ **Ma tbadel chay w ma ta3malch Ctrl+S** fil notebook wa9t l'exécution, sinon tekhsar l'exécution.
- Cellule 65 (grille LSTM/GRU) to93ed 8 dk sakta, normal. Hethika l'wa9t bech tfasar fih.

### 4. Wa9t l'exécution, fasarlou bil rapport

- Ochel `rapport/rapport.pdf` w emchi m3ah : données → EDA → ARIMA/VAR/GARCH → LSTM/GRU → évaluation.
- Les 3 messages lkbar :
  - 7atta modèle ma ghleb el marche aléatoire (Diebold-Mariano).
  - El GJR-GARCH-t houwa wa7dou elli 3andou intervalles mrigla (94,8 %).
  - El prix ma yetpredictech, ama el risque yetpredicta.

### 5. El partie R

- `run_all.py` ya3mel el Rmd wa7dou fil le5er (1 dk w 30 s).
- Ki ykammel (`Rmd rendu : notebooks/classical_R.html`), ochel `classical_R.html` fil navigateur : el socle classique fi R, w el comparaison m3a Python 3la 91 grandeur.

### 5 bis. Ken lprof y7eb ychouf el code R ymchi fi RStudio

1. Double-clic 3la `ts-project.Rproj` (fil racine). **Lazem t7el men hna** : houwa elli y5alli el code yel9a `config.yaml` w el données.
2. Fil onglet **Files**, ochel `notebooks/classical_R.R` (script R 3adi).
3. `Ctrl+Alt+T` : yexecuti el bloc (section) elli fih el curseur, w el résultats yetla3o fil Console w el graphes fil Plots. Wala `Ctrl+Shift+Enter` lel fichier lkol (1 dk 15 s). Tafsil bloc b bloc fi `docs/demo_R.md`.
4. Ma t7tejch t3awed el Python 9balha : el tableaux elli ya9rahom el R (`tab29`, `tab38`, `tab42`, `tab47`) déjà mawjoudin fil projet.

### 6. Warrih elli el résultats identiques (reproductibilité)

```powershell
git status
```

- Les tableaux elli tbadlou houma ken `tab31`, `tab32`, `tab34` w `tab41`. Fihom ken des durées de calcul, normal yetbadlou.
- Les notebooks w `classical_R.html` zeda yetla3o modifiés 5ater fihom wa9t l'exécution.
- Ken t7eb tchouf el diff : `git diff outputs/tables/tab41_choix_final.csv`. Tbadlet ken colonne el wa9t.

### 7. Ba3d el validation

```powershell
git checkout -- .
```

Yraja3 lprojet kima kén. **Ma ta3malch commit** lel sorties mta3 el démo.

## Plan B (ken ma famech wa9t, 13 dk barcha)

- Warrih el notebook déjà exécuté : `notebooks/main_python.ipynb` fih les sorties lkol, w zeda `classical_R.html` w `outputs/figures/`.
- Ken y7eb ychouf code ymchi live, lanci ken el partie Python bla R : `py -3.11 run_all.py --no-r`. Rod belek : el notebook Python lkol yo93ed 13 dk. Ama les sections 1 à 3 (données, EDA, ARIMA, VAR, GARCH) ykammlou fi 1 dk w 40 s ta9riban. Ki tousel l cellule 65 (début LSTM/GRU), tnajem to9of b `Ctrl+C` : lprof chef el socle classique ymchi live.
- Ken famma mochkla : `Ctrl+C` fil PowerShell yo9of l'exécution, w ba3dha `git checkout -- .` yraja3 kol chay.

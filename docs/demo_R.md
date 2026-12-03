# Démo R fi RStudio : el code ymchi, les graphes w les résultats

Fichier : **`notebooks/classical_R.R`**, script R 3adi (mouch Rmd). Fih 28 bloc, kol bloc section RStudio `# ---- nom ----` (nafs el noms elli fil tableaux louta).

## 9bal ma tebda

1. Double-clic 3la `ts-project.Rproj` (lazem, sinon el code ma yel9ach `config.yaml`).
2. Files → `notebooks` → `classical_R.R`.
3. **Kifech texecuti bloc :** 7ott el curseur fil bloc w a3mel **`Ctrl+Alt+T`** (Run current section). El code w el résultat yetla3o fil **Console**, w el graphes fil onglet **Plots**.
4. **Lazem temchi bel tartib** : kol bloc yesta3mel el variables mta3 elli 9ablou. Ken t7eb tnaggez l bloc mou3ayen : 7ott el curseur 9ablou w a3mel `Ctrl+Alt+B` (Run from beginning to line).
5. **Tout d'un coup :** `Ctrl+Shift+Enter` (Source with Echo) : el fichier lkol fi 1 dk 15 s, b les résultats. ⚠️ Ma testa3melch el bouton **Source** wa7dou : yexecuti ama ma ywarrich les résultats.
6. Liste des blocs : bouton **Outline** (fou9 3al imin mta3 l'éditeur). Clic 3la bloc bech temchilou.
7. Bech tkabber graphe : **Zoom** fil onglet Plots. Les flèches ← → bech traja3 lel graphes elli 9ablou.

Kol bloc ya5ou secondes. Ken `irf-fevd` (bootstrap 500 fois), `garch` w `dcc` ykounou a9al fi sor3a chwaya.

En ligne de commande (PowerShell, racine lprojet) : `& "C:\Program Files\R\R-4.6.2\bin\Rscript.exe" notebooks/classical_R.R`. Hna el graphes ymchiw l `Rplots.pdf`.

---

## El parcours bloc b bloc

### Section 0-1 : Environnement w données

| Bloc | Chnowa yetla3 | Chnowa t9oul |
| --- | --- | --- |
| `packages` | Tableau des versions (R 4.6.2, forecast, urca, vars, rugarch, rmgarch...). | « Nafs el seed 42 kima Python, w `here()` lel chemins relatifs. » |
| `donnees` | `2514 jours de bourse, du 2016-01-04 au 2025-12-31` | « Na9raw nafs el cache CSV mta3 Python, bech el données identiques 100 %. » |
| `quantmod` | Tableau : lignes quantmod vs cache, écart max. (Bla internet : « quantmod indisponible », normal.) | « quantmod ytala3 el données men Yahoo direct, n9arnouhom m3a el cache. » |
| `features` | Ma ywarri chay (y7seb log-prix, rendements, split 90/10). | « Rendement = 100 × Δ ln P, w split chronologique. » |
| `fig-prix` | 📈 **Graphe 1** : prix ajustés XOM w XLE. | « Twarri 2020 (COVID) w 2022 (Ukraine). » |

### Section 2 : Analyse exploratoire

| Bloc | Chnowa yetla3 | Chnowa t9oul |
| --- | --- | --- |
| `stats` | Moyenne 0,0319, écart-type 1,78, skewness −0,16, kurtosis 6,62, Jarque-Bera 4 142. | « Kurtosis kbira = queues épaisses → loi de Student fil GARCH. Nafs les chiffres mta3 Python. » |
| `acf` | 📈 **Graphe 2** : 6 ACF/PACF (log-prix, rendements, rendements²). | « Log-prix : ACF tahbet bchwaya = non stationnaire. Rendements : fil bande = bruit blanc. Rendements² : barcha significatifs = effets ARCH → GARCH. » |
| `stl` | Force de la saisonnalité w de la tendance. | « Saisonnalité = 0, ma famech saisonnalité. » |
| `fig-stl` | 📈 **Graphe 3** : décomposition STL (tendance, saisonnier, reste). | « El saisonnier ta9riban plat. » |
| `outliers` | 15 jours extrêmes XOM, 18 XLE. | « 5alinehom : chocs réels, el GARCH ymodelizihom. » |
| `stationnarite` | ADF w KPSS. | « H₀ mte3hom 3aks ba3dhhom. Log-prix I(1), rendements I(0) → d = 1. » |
| `zivot` | Zivot-Andrews : stat −3,79, rupture 2021-12-20 ; −4,21, rupture 2020-01-06. | « Même b rupture, racine unitaire mouch rejetée. » |

### Section 3.1 : ARIMA

| Bloc | Chnowa yetla3 | Chnowa t9oul |
| --- | --- | --- |
| `arima` | Tableau AIC/BIC des candidats (ARIMA(0,1,0) AIC = 9 037,1). | « ARIMA(p,1,q) 3al log-prix = ARMA(p,q) 3al rendements. » |
| `auto-arima` | AIC → ARIMA(5,1,0) ; **BIC → ARIMA(0,1,0)**. | « Fi Python AIC 5tar (3,1,2) : el vraisemblance fiha barcha sommets, el choix AIC instable. El BIC nafs el choix fil zouz langages. » |
| `sarima` | Coefficient SAR = 0,058, ΔAIC = −5,67. | « Gain sghir, w Wald robuste mouch significatif → SARIMA mafsou5. » |
| `diagnostics-arima` | Ljung-Box 34,9 ; Jarque-Bera 4 142 ; ARCH-LM 441. 📈 **Graphe 4** : résidus + ACF + histogramme. | « El moyenne mrigla, ama el variance mouch constante (ARCH-LM = 441) → GARCH. » |

### Section 3.2 : VAR, Granger, cointégration

| Bloc | Chnowa yetla3 | Chnowa t9oul |
| --- | --- | --- |
| `var` | Ordres : AIC 9, HQ 7, BIC 1 ; coefficients VAR(1) ; stabilité. | « `VARselect` mta3 R ma yjarrebch l'ordre 0, 3lech el BIC ya3ti 1 w mouch 0 kif Python. » |
| `granger` | XLE → XOM : p = 0,009 classique, **p = 0,195 HC3**. | « Granger = prédictibilité, mouch causalité. B test robuste, ma famech. » |
| `irf-fevd` | 📈 **Graphe 5** : IRF, réponse de XOM à un choc XLE. Tableau FEVD. | « Réponse +1,63 % nafs nhar, w 0 ba3dha. FEVD 84 % wala 0 % 7asb l'ordre de Cholesky. » |
| `cointegration` | Engle-Granger, Johansen trace (14,46 ; 15,80 ; 21,63). | « Cointégration faible. » |
| `vecm` | β(XLE) = −1,125, α, demi-vie 63,6 jours. | « Equilibre de long terme ln XOM ≈ 1,13 × ln XLE. El écart ye5ou ~2 chhar bech yon9os bel nos. » |

### Section 3.3 : GARCH

| Bloc | Chnowa yetla3 | Chnowa t9oul |
| --- | --- | --- |
| `garch` | Tableau GARCH(1,1)-normale, GARCH(1,1)-t, GJR(1,1)-t : α, γ = 0,042, β = 0,936, ν = 7,5. | « Student a7sen mel normale, γ > 0 = effet de levier. » |
| `garch-diag` | Ljung-Box sur z w z², ARCH-LM = 14,5, KS p = 0,45. | « El GARCH na7a 97 % mel effet ARCH. » |
| `fig-garch` | 📈 **Graphe 6** : volatilité conditionnelle annualisée. | « Pic en mars 2020 (COVID + guerre des prix du pétrole). » |

### Section 4-6 : Comparaison m3a Python w vérifications

| Bloc | Chnowa yetla3 | Chnowa t9oul |
| --- | --- | --- |
| `comparaison` | **Tableau de 91 grandeurs** : Python, R, écart, verdict. | « 71 identiques, 14 très proches, 6 écarts lkol mfassrin. 7atta conclusion ma tbadlet. » |
| `verification-ecarts` | El écarts yetna7aw ki nfardhou nafs el réglage (ADF 18 retards, ARIMA nafs départ, GARCH nafs paramètres). | « El écarts jeyin men réglages par défaut, mouch men erreur. » |
| `diebold-mariano` | DM R (`forecast::dm.test`) vs DM Python : écart 0. | « El DM elli codinah à la main fi Python ya3ti exactement nafs el résultat mta3 R. » |
| `dcc` | a = 0,027, b = 0,968 (rmgarch) vs a = 0,026, b = 0,970 (Python). | « Bel z mta3 Python, el étape 2 en R ta3ti nafs a w b. El écart jey mel GARCH univariés. » |

---

## Ken lprof y7eb ybadel 7aja live

Exemples sghar, ma ybadlou 7atta fichier fil projet (ken t7ottha fil Console) :

```r
# Ljung-Box à 20 retards au lieu de 10
Box.test(e_rw, lag = 20, type = "Ljung-Box")

# Résumé complet du GJR-GARCH-t (coefficients, erreurs-types, p-values)
gjr

# Prévision de la volatilité à 10 jours
ugarchforecast(gjr, n.ahead = 10)

# Tableau de comparaison complet, trié par écart
cmp_out[order(-cmp[["écart relatif"]]), ]
```

## Ba3d el démo

El script yerja3 yekteb el tableaux `tab30`, `tab43`, `tab48` (b nafs el valeurs). Ken git ywarrihom modifiés, fil PowerShell : `git checkout -- .` bech traja3 kol chay.

# El notebook cellule b cellule (bil tounsi)

Fichier `notebooks/main_python.ipynb` : 83 cellules de code. El numéro houwa nafsou elli yetla3 fil console (`cellule N/83`).

**Kifech tjaweb ki lprof ywarrik cellule :**

1. **Chnowa ta3mel** : jomla wa7da.
2. **3lech** : el choix elli warah (w chnowa l'alternative).
3. **Chnowa tetla3** : el tableau wala el figure, w el chiffre lmohem.

**9a3da 3ama :** el logique lkol fi `src/*.py`. El notebook ken ynadi el fonctions (`data.`, `eda.`, `C.` = classical, `D.` = deep, `EV.` = evaluation, `X.` = extensions) w ba3d ya3mel `save_table` / `save_fig`. Ken y9ollek « win el code mta3 el test ? », 9ollou : « fi `src/classical.py`, el notebook ken ynadih ».

---

## Section 1 : Données (cellules 1 à 13)

| Cellule | Chnowa ta3mel | 3lech / chnowa tetla3 |
| --- | --- | --- |
| **1** | Imports, tal9a racine lprojet (dossier elli fih `config.yaml`), seed 42, w ta3ti les versions des packages. | Bech el notebook yemchi soit men `notebooks/` soit mel racine. El cahier y7eb awel cellule twarri les versions. |
| **2** | Ta9ra `config.yaml` w twarri les paramètres : tickers, dates, split 0,9, seed 42. | Kol paramètre fi blasa wa7da : ken nbadlou date, nbadlouha fil config ken. |
| **3** | `data.load_raw()` : tchargi XOM, XLE w Brent. | Ta9ra el **cache** `data/raw/*.csv`. Ma net3awdouch netala3ou men Yahoo 5ater Yahoo y3awed y7seb el Adj Close ki ykoun famma dividende, w el résultats yetbadlou. |
| **4, 5, 6** | Awel w e5er 5 stour mta3 XOM, XLE, Brent. | Contrôle : el dates s7a7 (2016-01-04 → 2025-12-31) w les colonnes mrigla. |
| **7** | Rapport des valeurs manquantes → **tab01**. | 0 NaN fi XOM w XLE (2 514 jours). El Brent fih 2 jours na9sin w 3 jours zeyda (calendrier mta3ou mouch kif el bourse US). |
| **8** | Twarri el jours elli fihom el calendriers ma yet9ablouch. | Bech netsakrou elli houma jours fériés, mouch erreurs. |
| **9** | Tableau des variables dérivées → **tab02**. | Définitions : log-prix, rendement = 100 × Δ ln P, volatilité réalisée 21 j, moyenne mobile 50 j. |
| **10** | `build_features` : tabni el panel (prix alignés + variables). | **Ma 3malnech ffill** : ken ncopiw el prix mta3 el bera7, ya3tina rendements = 0 elli ma sarouch, w el GARCH yetbiasa. Ma 7atinech `freq="B"` 5ater y3awed y7ot les jours fériés. |
| **11** | T7seb el NaN fi kol colonne w tfasar men win jew. | NaN « mécaniques » ken : 1 lel rendement (awel nhar ma 3andouch bera7), 21 lel vol, 49 lel moyenne mobile. |
| **12** | Split chronologique 90/10 → **tab03**, w tsajel les séries préparées. | Train : 2 262 jours (2016-01-04 → 2024-12-27). Test : 252 jours (2024-12-30 → 2025-12-31). **Jamais shuffle** : sinon nesta3mlou el moste9bel bech nprédictiw el madhi. |
| **13** | **Figure 1** : prix ajustés de XOM w XLE, coupure train/test. | Twarri el crises (2020, 2022) w el période test. |

**Jomla lel prof :** « 5dhina Adj Close 5ater fih les dividendes, ma 3malnech ffill bech ma n5al9ouch rendements nuls, w el split chronologique bech ma ykounech famma fuite d'information. »

---

## Section 2 : Analyse exploratoire (cellules 14 à 32)

| Cellule | Chnowa ta3mel | 3lech / chnowa tetla3 |
| --- | --- | --- |
| **14** | Import `eda`, `TRAIN = train`, w fonction `shade` elli tlawen les crises (COVID, Ukraine) fil graphes. | **El EDA lkol 3al train ken** : el test ma nchoufouhech 9bal el section 6. |
| **15** | **Figure 2** : prix base 100, rendements, volatilité réalisée. | Twarri el volatility clustering : el périodes agitées yjiw m3a ba3dhhom. |
| **16** | Statistiques descriptives → **tab04**. | Moyenne ≈ 0,03 %/jour, écart-type 1,78 % (XOM). Kurtosis kbira = queues épaisses → ba3d n5tarou loi de Student. |
| **17** | Test de moyenne robuste HAC (Newey-West) → **tab04b**. | El t classique yefrodh variance constante, w hiya mouch constante. Résultat : el moyenne mouch significative (p = 0,39 lel XOM) → el modèle ma3andouch dérive. |
| **18** | **Figure 3** : ACF/PACF des log-prix. | ACF tahbet bchwaya bchwaya = série non stationnaire (racine unitaire). |
| **19** | **Figure 4** : ACF/PACF des rendements. | Ta9riban kol chay fil bande : bruit blanc fil moyenne. |
| **20** | Ljung-Box robuste → **tab05** (rendements bruts, standardisés, bla 2020). | Ljung-Box brut yrejeti, ama 3al rendements standardisés p = 0,98 w bla 2020 p = 0,44. Ya3ni l'autocorrélation jet mel **variance**, mouch mel moyenne. |
| **21** | **Figure 5** : ACF des rendements au carré → **tab06**. | Les 40 retards significatifs (max 0,32). El amplitude prévisible → **GARCH**. |
| **22** | Force de la saisonnalité STL (périodes 5, 21, 252) → **tab07**. | Saisonnalité faible barcha. |
| **23, 24** | **Figures 6 et 7** : STL du log-prix XOM, période 5 w 252. | Twarri tendance + saisonnier + reste. El saisonnier ta9riban 0. |
| **25** | Effet jour de la semaine (Kruskal-Wallis lel moyennes, Levene lel variances). | Contre-vérification directe 3al rendements : ma famech effet semaine. |
| **26** | Détection des outliers (IQR glissant 63 j, k = 3), comptage par année. | 11 jours m3a ba3dhhom fi XOM w XLE (chocs communs). |
| **27** | Liste des outliers → **tab08**, w sajel l'indicatrice fi `data/processed/outliers.csv`. | **Ma fasa5nehomch** : chocs réels (guerre des prix 2020-03-09, vaccin 2020-11-09, tarifs avril 2025). El GARCH lazem ychoufhom. |
| **28** | **Figure 8** : rendements w bornes, outliers bil a7mar. | |
| **29** | Sensibilité : 16 réglages (fenêtre × k) → **tab08b**. | El nombre ybadel men 11 l 66 7asb el réglage. |
| **30** | Noyau stable → **tab08c**. | 11 jours (XOM) w 14 (XLE) yetla3o fi 12 réglages 3al 16 au moins, w lkol mawjoudin fil réglage mta3na. |
| **31** | ADF **w** KPSS → **tab09**. | H₀ mte3hom 3aks ba3dhhom (ADF : racine unitaire ; KPSS : stationnaire). Log-prix : ADF ma yrejetich (p = 0,76), KPSS yrejeti (p < 0,01) → I(1). Rendements : el 3aks → I(0). Donc **d = 1**. |
| **32** | Zivot-Andrews → **tab10**. | Test bel rupture : yetsaker elli el krach 2020 ma 5ala9ch fausse racine unitaire (Perron 1989). Racine unitaire toujours mouch rejetée. |

**Jomla lel prof :** « Les rendements bruit blanc fil moyenne, ama el carrés mte3hom autocorrélés : el prix ma yetpredictech, ama el volatilité tetpredicta. Hedha 3lech 3malna GARCH. »

---

## Section 3.1 : ARIMA (cellules 33 à 41)

| Cellule | Chnowa ta3mel | 3lech / chnowa tetla3 |
| --- | --- | --- |
| **33** | `returns_for_model` : 2 261 rendements en %, index positionnel. | Convention : ARIMA(p,1,q) 3al log-prix = ARMA(p,q) 3al rendements. Index positionnel 5ater el calendrier boursier irrégulier. |
| **34** | Candidats manuels Box-Jenkins : (0,0), (1,0), (0,1), (1,1), avec/sans dérive → **tab11**. | Men l'ACF/PACF (figure 4) : ordres sghar. |
| **35** | `ndiffs` / `nsdiffs` (pmdarima) w `auto_arima` b AIC w b BIC. | Confirmation d = 1, D = 0. AIC y5tar **ARIMA(3,1,2)**, BIC y5tar **ARIMA(0,1,0)** (marche aléatoire). |
| **36** | Grille AIC/BIC pour p, q ≤ 3 → **tab12**. | Bech nchoufou ken el choix automatique optimum wadh7 wala isolé. |
| **37** | Coefficients w racines de l'ARIMA(3,1,2) → **tab13**. | Racines AR w MA ta9riban kifkif (modules 1,047 et 1,075) : yetna7aw m3a ba3dhhom → modèle quasi non identifié. Coefficients kbar w opposés (−1,66 / +1,65). |
| **38** | Robustesse des critères : bla 2020 w 3al rendements standardisés → **tab14**. | El gain d'AIC mta3 (3,1,2) jey men 2020 : yetbadel (+9,2) 3al standardisés. |
| **39** | SARIMA s = 5 : 3 versions, test LR → **tab15**. | AIC w LR yfavoriziw, ama Wald robuste p = 0,12, BIC ma yra ken chay. Rodd belek : s = 5 mouch semaine fixe (82 % ken mel couples (t, t−5) nafs nhar 5ater el fériés). **SARIMA mafsou5.** |
| **40** | Diagnostics des résidus des 2 modèles → **tab16**. | Ljung-Box (ddl na9sin p+q), Jarque-Bera, ARCH-LM. Marche aléatoire : LB standardisé p = 0,98 ✔ ; JB = 4 142 w ARCH-LM = 441 ✘ → el GARCH y3alej hedhom. |
| **41** | **Figures 9 et 10** : `plot_diagnostics` (résidus, histogramme, Q-Q, ACF). | |

**Jomla lel prof :** « 5tarna ARIMA(0,1,0) : BIC y5tarou, el (3,1,2) racines mte3ou yetna7aw w el gain mte3ou jey men 2020. 5allina el (3,1,2) concurrent fil section 6. »

---

## Section 3.2 : VAR, Granger, cointégration, VECM (cellules 42 à 53)

| Cellule | Chnowa ta3mel | 3lech / chnowa tetla3 |
| --- | --- | --- |
| **42** | `R_pair` (rendements) w `L_pair` (log-prix). Corrélation des rendements. | VAR 3al rendements (stationnaires), cointégration 3al log-prix (I(1)). Corrélation = 0,915. |
| **43** | Critères AIC, BIC, HQ, FPE jusqu'à 10 retards → **tab17**, robustesse → **tab17b**. | AIC = 9, HQ = 7, **BIC = 0**. Bla 2020 wala 3al standardisés : el 4 critères y5tarou 0. |
| **44** | VAR(0), VAR(1), VAR(7), VAR(9) + diagnostics → **tab18**. | Stabilité (valeurs propres < 1), Portmanteau, normalité, ARCH. Ken VAR(0) yfout el Portmanteau standardisé (p = 0,77). |
| **45** | Coefficients du VAR(1), complet w bla 2020 → **tab18b**. | Bech nchoufou stabilité des coefficients. |
| **46** | Granger (F classique, HC3, HAC, bla 2020) → **tab19**. | Granger = **prédictibilité incrémentale, mouch causalité**. Classique yrejeti, robuste bla 2020 ma yrejetich → pas de Granger robuste. |
| **47** | Engle-Granger, fil zouz sens → **tab20**. | Avec constante : rejet à 5 % (p = 0,037). Avec tendance : la. |
| **48** | Johansen (trace w λmax) pour k = 0, 6, 8 → **tab21**. | Bel ordre robuste : rejet à 10 % ken (trace 14,73 < 15,49). Cointégration **faible**. |
| **49** | Cointégration par sous-période (2016-2019, 2021-2024) → **tab22**. | Ma famech fi 7atta sous-période : relation fragile. |
| **50** | VECM r = 1, k = 0 → **tab23**, demi-vie de l'écart. | β : ln XOM ≈ 1,128 × ln XLE − 0,453. α ma7adech significatif. Demi-vie **62,6 jours** (b β′α, w l'AR(1) mta3 l'écart ya3ti nafs el valeur). |
| **51** | Diagnostics du VECM → **tab24**. | |
| **52** | **Figure 11** : écart à l'équilibre ± 2 écarts-types. | Ydour 7ol 0 ama b excursions twal (chhar). |
| **53** | IRF w FEVD fil zouz ordres de Cholesky → **tab24b**, **tab24c**, **figure 11b**. | Choc XLE → XOM +1,63 % **nafs nhar**, w 0 mel nhar el theni. FEVD : 84 % wala 0,3 % 7asb l'ordre → ma tnajemch t9oul chkoun ysayer chkoun. |

**Jomla lel prof :** « Ma famech dynamique retardée : el lien bin XOM w XLE contemporain (nafs nhar). Cointégration faible, 3malna VECM conditionnellement kima y7eb el cahier. »

---

## Section 3.3 : GARCH (cellules 54 à 62)

| Cellule | Chnowa ta3mel | 3lech / chnowa tetla3 |
| --- | --- | --- |
| **54** | ARCH-LM 3al résidus de la marche aléatoire. | Point de départ : ARCH-LM(5) = 441, p < 0,0001 → effets ARCH présents. |
| **55** | 4 structures (GARCH(1,1), (1,2), (2,1), GJR(1,1)) × 3 lois (normale, Student, Student asymétrique) → **tab25**. | Student y9ad +37,5 points de vraisemblance. GJR(1,1)-t a7sen AIC w BIC. |
| **56** | GJR-t avec constante vs sans. | μ mouch significatif → moyenne nulle. |
| **57** | Coefficients GARCH(1,1)-t w GJR(1,1)-t → **tab26**, persistance, demi-vie. | GJR : α = 0,043, γ = 0,042 (p = 0,004, effet de levier), β = 0,935, ν = 7,5. Persistance ≈ 0,999. |
| **58** | GARCH par sous-période → **tab27**. | Persistance 0,893 sur 2016-2019 : el 0,999 manfou5 bel rupture 2020 (Lamoureux-Lastrapes). |
| **59** | Diagnostics des résidus standardisés de 4 modèles → **tab28**. | LB sur z : p ≈ 0,97 ; ARCH-LM tahbet men 441 l 14 ; KS contre Student p = 0,46. |
| **60** | **Figure 12** : z_t, ACF de z w z², Q-Q contre Student. | |
| **61** | **Figure 13** : volatilité conditionnelle vs volatilité réalisée, avec événements. | Corrélation 0,97. Pic 107,4 % le 2020-03-19. |
| **62** | **Figure 14** : courbe d'impact des chocs. | Choc −3 % → variance 3,87 ; +3 % → 3,49. Les mauvaises nouvelles ykabrou el risque akther. |

**Jomla lel prof :** « GARCH yprédicti l'amplitude, mouch el sens. 5tarna GJR(1,1)-t : effet de levier significatif w queues épaisses. »

---

## Section 3.4 : Export pour R (cellule 63)

| Cellule | Chnowa ta3mel | 3lech |
| --- | --- | --- |
| **63** | Tlem ~80 valeurs clés (ADF, AIC, VAR, Johansen, VECM, GARCH...) fi **tab29_reference_python.csv**. | El Rmd ya9ra el fichier hedha w y9arenhom m3a R (**tab30**, 91 grandeurs). 3lech hedha l'ordre obligatoire : Python 9bal, R ba3d. |

---

## Section 4 : LSTM / GRU (cellules 64 à 70) — Python ken

| Cellule | Chnowa ta3mel | 3lech / chnowa tetla3 |
| --- | --- | --- |
| **64** | `make_windows` : fenêtres 20 w 60 jours, w twarri les 5 folds walk-forward. | Cible = **10 log-rendements** el jeyin (sortie directe), mouch el prix. Folds chronologiques, apprentissage ykbar. |
| **65** | **Grille** : 2 fenêtres × 2 tailles × 2 dropouts × 2 modèles × 5 folds = 80 entraînements → **tab31**. | Hedhi el cellule elli to93ed **~8 dk sakta**. Choix 3al folds du train ken, jamais el test. |
| **66** | Ta5tar a7sen config par **gain moyen vs zéro** → **tab32**. | Mouch RMSE brut 5ater fenêtre 60 ma t9ayamch nafs les jours. Résultat : LSTM (20 ; 64 ; 0,2), GRU (20 ; 32 ; 0,4). 7atta config ma ghelbet el zéro en moyenne. |
| **67** | Modèles finaux 3al train lkol, 3 seeds (42, 43, 44) → **figure 15** (courbes de perte), **tab33**. | Perte de validation plate men awel époque : ma yet3alem chay. |
| **68** | **Figure 16** : prévisions LSTM à 1 jour 3al e5er fold. | Prévisions ta9riban constantes (écart-type 0,06 % contre 1,3 % lel rendements) : y3awed yel9a el marche aléatoire. |
| **69** | Hybride ARIMA(3,1,2) + LSTM 3al résidus → **tab34**. | Ma ghleb el marche aléatoire fi 7atta fold. |
| **70** | Synthèse → **tab35**, w tsajel les prévisions du test fi `data/processed/deep_test_forecasts.csv`. | RMSE moyen : marche aléatoire 1,8450 ; LSTM 1,8472 ; GRU 1,8482 ; hybride 1,8527. |

**Jomla lel prof :** « El réseau ma l9a chay yet3almou 5ater el moyenne bruit blanc. Zedna 3 seeds w early stopping w scaler 3al train ken bech ma ykounech fuite. »

---

## Section 6 : Évaluation sur le test (cellules 71 à 79)

| Cellule | Chnowa ta3mel | 3lech / chnowa tetla3 |
| --- | --- | --- |
| **71** | 252 origines, ré-estimation kol 20 jours ; prévisions de tous les modèles. | Prévision wa7da ta3ti ken 10 erreurs : ma tkafich lel Diebold-Mariano. 13 estimations, ama l'état (derniers rendements, variance GARCH) yetbadel kol nhar. |
| **72** | **Figure 17** : prévision à 10 jours men e5er nhar du train. | 100,69 $ le 2024-12-27, 103,75 $ ba3d 10 jours. 7atta modèle ma tna l'hausse. |
| **73** | **Tableau unique** MSE/RMSE/MAE/MAPE 3al prix en $ → **tab36**, **figure 18** (RMSE relatif). | RMSE h = 10 : marche aléatoire 4,650 $, VAR(1) 4,628 $ (gain 0,5 %). MAPE jamais 3al rendements. |
| **74** | Couverture des intervalles 95 % → **tab37**, **figure 19**. | Variance constante : 98 % (trop larges). **GJR-GARCH-t : 94,8 %**. |
| **75** | Diebold-Mariano (codé à la main, HAC h−1 retards, correction HLN) → **tab38**, **tab38b**. | 7atta modèle ma a7sen mel marche aléatoire (VAR(1) p = 0,69). LSTM, GRU, hybride a5yeb significativement à h = 10. Vérifié en R b `forecast::dm.test`. |
| **76** | Évaluation de la variance (QLIKE) → **tab39**, paramètres ré-estimés → **tab40**, **figure 20**. | QLIKE : GARCH 1,732 (a7sen), EWMA 1,738, constante 1,844 (p = 0,075). |
| **77** | Choix final : performance, interprétabilité, coût → **tab41**. | Niveau du prix → marche aléatoire. Risque → marche aléatoire + GJR-GARCH-t. |
| **78** | Exporte les erreurs → **tab42**. | Lel Rmd bech y3awed Diebold-Mariano en R (**tab43**). |
| **79** | Prévision men e5er date (2025-12-31), GJR-t ré-estimé 3al el données lkol, 20 000 simulations. | Hedhom el valeurs elli mchaw lel LLM fil prompt 3. |

**Jomla lel prof :** « El prix ma yetpredictech, ama el risque yetpredicta : el GARCH houwa wa7dou elli 3andou intervalles mrigla. »

---

## Section 7 : Extensions (cellules 80 à 83)

| Cellule | Chnowa ta3mel | 3lech / chnowa tetla3 |
| --- | --- | --- |
| **80** | Corrélation glissante 60 j (XOM–XLE, XOM–Brent, XLE–Brent) → **tab44**, **tab44b**, **figure 21** b événements sourcés. | XOM–XLE : 0,82 (2016-2019) → 0,93 (2021-2024). Bande de Fisher = ordre de grandeur ken. |
| **81** | VARX b Brent du jour w Brent de la veille → **tab45**, **figure 22**. | Brent du jour : coefficient 0,371, R² men 0,4 % l 27,9 % (**explicatif**). Brent de la veille : p = 0,86 (**mouch prédictif**). |
| **82** | VARX 3al test (252 origines) → **tab46**, **tab46b**. | Ma ya3melch a7sen mel VAR(1) : 4,628 $ lel zouz à h = 10. |
| **83** | DCC-GARCH codé à la main → **tab47** à **tab47e**, **figure 23**. | a = 0,026, b = 0,970 : corrélation dynamique w persistante. Engle-Sheppard : corrélation mouch constante. Vérifié b `rmgarch` fil Rmd (**tab48**). |

---

## Les pièges elli lprof ynajem y7ottek fihom

- **« 3lech el notebook ma fihech el code mta3 el tests ? »** → El logique fi `src/`, el notebook ynadi w yfasar. Hedha choix d'architecture bech el code yet3awed (el section 6 tesst3mel nafs les fonctions).
- **« Chnowa `save_table` ? »** → Fonction fi `src/utils.py` : tsajel el CSV fi `outputs/tables/` b fins de ligne LF bech git ma yra7och el fichiers modifiés kol exécution.
- **« 3lech `TRAIN` w mouch `panel` fil section 2 w 3 ? »** → Kol choix (d, ordres, lois) yet3mel 3al train ken. El test ma nmessouh ken fil section 6.
- **« 3lech index positionnel ? »** → El calendrier boursier fih fériés : ken n7ottou index daté b fréquence, statsmodels y3awed y7ot les jours elli na9sin.
- **« Cellule 65 3lech to93ed barcha ? »** → 80 entraînements de réseaux (16 configs × 5 folds). Les autres cellules ykammlou fi secondes.
- **« Ken nbadlou el seed ? »** → Les modèles classiques ma yetbadlouch (estimation déterministe). Les réseaux yetbadlou chwaya, 3lech 3malna moyenne de 3 seeds.

# Structure de la présentation (pour Yassine)

Présentation d'environ 15 minutes, 16 diapositives, en trois parties (une par membre). Pour chaque diapositive : le titre, le contenu à mettre, la figure à insérer et ce qu'il faut dire. Tous les chiffres viennent des tableaux de `outputs/tables/` ; ne pas en ajouter d'autres sans vérifier.

**Où sont les figures :**
- `outputs/figures/` : figures du notebook Python (`fig01` à `fig23`) ;
- `outputs/figures_R/` : figures produites par le script R `notebooks/classical_R.R` (`figR01` à `figR06`).

**Règles de mise en page :** une idée par diapositive, au plus 4 puces, un seul chiffre clé mis en avant. Logo TEK-UP sur la page de titre (`rapport/logo_tekup.png`, dans le dépôt). Toujours indiquer le numéro de la figure sous l'image.

---

## Partie 1 : données et analyse exploratoire (Aziz, environ 5 min)

### Diapo 1 : Titre
- Modélisation et prévision d'une série financière multidimensionnelle : ExxonMobil (XOM) et son secteur (XLE)
- Mini-projet Séries Temporelles, TEK-UP 2026
- Aziz Bellaaj, Mohamed Yassine Khiari, Ilyes Ouni

### Diapo 2 : Problématique et données
- Peut-on prévoir le prix de XOM à 1–10 jours ? Peut-on prévoir son risque ?
- XOM, XLE (Adj Close, Yahoo Finance) et Brent en variable exogène, journalier, 2016–2025
- 2 514 jours de bourse ; train 2 262 jours (jusqu'au 2024-12-27), test 252 jours (2025)
- Figure : `figures/fig01_prix_train_test.png`
- À dire : découpage chronologique 90/10, jamais de mélange ; tous les choix sont faits sur le train.

### Diapo 3 : Les rendements et la volatilité
- Rendement = 100 × Δ ln P
- Les périodes agitées se regroupent : 2020 (COVID, guerre des prix du pétrole), 2022 (Ukraine)
- Queues épaisses : excès de kurtosis 6,6 ; Jarque-Bera = 4 142
- Figure : `figures/fig02_series_rendements_volatilite.png`

### Diapo 4 : Stationnarité
- ADF et KPSS, aux hypothèses nulles opposées
- Log-prix : ADF ne rejette pas (p = 0,76), KPSS rejette (p < 0,01) → non stationnaire
- Rendements : l'inverse → stationnaires. Donc **d = 1**
- Zivot-Andrews (rupture à date inconnue) : la racine unitaire n'est toujours pas rejetée
- Figure : `figures_R/figR02_acf_pacf.png` (ACF du log-prix qui décroît très lentement)

### Diapo 5 : Prix imprévisible, volatilité prévisible
- Rendements : pas d'autocorrélation une fois la volatilité neutralisée (Ljung-Box standardisé p = 0,98)
- Rendements au carré : 40 retards significatifs → effets ARCH
- Message : la moyenne est un bruit blanc, l'amplitude ne l'est pas
- Figure : `figures/fig05_acf_pacf_rendements_carres.png`

---

## Partie 2 : modèles classiques en Python et en R (Yassine, environ 5 min)

### Diapo 6 : ARIMA
- `auto_arima` : l'AIC choisit ARIMA(3,1,2), le BIC choisit ARIMA(0,1,0) (marche aléatoire)
- ARIMA(3,1,2) : racines AR et MA presque identiques, gain d'AIC qui vient de 2020
- Retenu : **ARIMA(0,1,0)** ; SARIMA s = 5 testé puis écarté (coefficient non significatif, p = 0,12)
- Résidus : ARCH-LM = 441 → la variance n'est pas constante
- Figure : `figures_R/figR04_residus_arima.png`

### Diapo 7 : VAR et causalité de Granger
- VAR sur les rendements : sans 2020, tous les critères choisissent 0 retard
- Granger : significatif avec le test classique, plus avec les tests robustes (HC3 : p = 0,195)
- Granger = prédictibilité, pas causalité
- Choc sur XLE → XOM +1,63 % le jour même, puis plus rien
- Figure : `figures_R/figR05_irf.png` (le point 1 de l'axe correspond au jour 0)

### Diapo 8 : Cointégration et VECM
- Engle-Granger : rejet à 5 % (p = 0,037) ; Johansen : à 10 % seulement → cointégration faible
- Équilibre de long terme : ln XOM ≈ 1,128 × ln XLE − 0,453
- Demi-vie de l'écart : 62,6 jours
- Figure : `figures/fig11_ecart_cointegration.png`

### Diapo 9 : GARCH
- GJR(1,1) à loi de Student retenu : meilleur AIC et BIC
- Effet de levier : γ = 0,042 (p = 0,004), les baisses augmentent davantage le risque
- ν ≈ 7,5 (queues épaisses) ; l'ARCH-LM passe de 441 à 14
- Persistance 0,999 gonflée par 2020 (0,893 sur 2016–2019)
- Figure : `figures_R/figR06_volatilite_garch.png` (pic à 107 % en mars 2020)

### Diapo 10 : Même résultats en R et en Python
- Le socle classique est codé deux fois : Python (statsmodels, arch) et R (forecast, urca, vars, rugarch)
- 91 grandeurs comparées : 71 identiques, 14 très proches, 6 écarts tous expliqués (réglages par défaut)
- Aucune conclusion ne change
- Visuel : extrait du tableau `outputs/tables/tab30_comparaison_R_python.csv` (5–6 lignes)

---

## Partie 3 : deep learning, évaluation et conclusion (Ilyes, environ 5 min)

### Diapo 11 : LSTM et GRU
- Cible : les 10 log-rendements suivants (jamais le prix brut)
- Hyperparamètres choisis en walk-forward sur 5 folds du train (80 entraînements), 3 seeds
- Aucune configuration ne bat la marche aléatoire ; l'hybride ARIMA + LSTM non plus
- Figure : `figures/fig16_lstm_previsions_fold5.png` (prévisions quasi plates)

### Diapo 12 : Protocole d'évaluation
- 252 origines sur le test, prévision à h = 1 à 10 jours
- Modèles classiques ré-estimés tous les 20 jours
- Métriques sur le prix en dollars (RMSE, MAE, MAPE), un seul tableau
- Figure : `figures/fig17_prevision_illustrative.png`

### Diapo 13 : Personne ne bat la marche aléatoire
- RMSE à 10 jours : marche aléatoire 4,650 $, VAR(1) 4,628 $ (gain de 0,5 %)
- Diebold-Mariano : aucun modèle significativement meilleur (VAR(1) : p = 0,69)
- LSTM, GRU et hybride significativement moins bons à 10 jours
- Figure : `figures/fig18_rmse_relatif.png`

### Diapo 14 : Le risque, lui, se prévoit
- Intervalles à 95 % : variance constante → couverture de 98 % (trop larges)
- GJR-GARCH-t → **94,8 %**, le seul bien calibré
- Figure : `figures/fig19_intervalles_test.png`

### Diapo 15 : Extensions
- Corrélation XOM – XLE : 0,82 (2016–2019) → 0,93 (2021–2024)
- Brent : explique les mouvements du jour (R² de 0,4 % à 28 %), ne prévoit pas ceux du lendemain
- DCC-GARCH : corrélation dynamique et persistante (a = 0,026, b = 0,970)
- Figure : `figures/fig21_correlation_glissante.png` ou `figures/fig23_dcc_garch.png`

### Diapo 16 : Conclusion
- Pour le niveau du prix : la marche aléatoire (marché efficace à court terme)
- Pour le risque : marche aléatoire + GJR-GARCH-t
- Limites : test plus calme que le train, FinBERT non réalisé
- Message final : le prix ne se prévoit pas, le risque si

---

## Après la présentation

Démo prévue : le script R dans RStudio (étapes dans `docs/demo_R.md`) et le notebook Python (`docs/demo_validation.md`).

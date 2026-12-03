# =============================================================================
# Mini-projet Séries Temporelles TEK-UP 2026 : socle classique en R
# Données, analyse exploratoire, ARIMA, VAR, cointégration, VECM, GARCH,
# comparaison avec Python, vérification de Diebold-Mariano et du DCC-GARCH.
#
# Auteurs : Aziz Bellaaj, Mohamed Yassine Khiari, Ilyes Ouni
#
# Exécution dans RStudio :
#   1. ouvrir le projet par ts-project.Rproj (racine), pour que here() trouve config.yaml ;
#   2. packages, une seule fois : source("install_packages.R") ;
#   3. ouvrir ce fichier, puis au choix :
#      - Ctrl+Alt+T : exécute la section où se trouve le curseur (sections « # ---- nom ---- »,
#        liste dans le menu Outline), dans l'ordre, car chaque section utilise les précédentes ;
#      - Ctrl+Entrée : ligne par ligne ;
#      - Ctrl+Maj+Entrée (Source with Echo) : tout le fichier, résultats affichés.
#      Les graphes s'affichent dans l'onglet Plots (flèches pour revenir aux précédents).
# En ligne de commande, depuis la racine : Rscript notebooks/classical_R.R
#
# Le script relit les tableaux exportés par le notebook Python (outputs/tables/tab29, tab38,
# tab42, tab47, tab47c), déjà présents dans le projet.
# Même contenu que notebooks/classical_R.Rmd (version avec texte, rendue en classical_R.html).
# =============================================================================

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# 0. ENVIRONNEMENT
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

# ---- packages --------------------------------------------------------------
suppressPackageStartupMessages({
  library(here); library(yaml)
  library(xts); library(zoo); library(quantmod)
  library(forecast); library(tseries); library(urca); library(vars)
  library(lmtest); library(sandwich); library(FinTS); library(rugarch); library(rmgarch)
})
# Seed fixée : seule source d'aléa ici, l'initialisation éventuelle de l'optimiseur de rugarch.
set.seed(42)
# Chemins relatifs à la racine du projet (repérée par ts-project.Rproj ou le dossier .git) : aucun chemin local en dur.
cfg <- yaml::read_yaml(here("config.yaml"))
pk <- c("quantmod", "xts", "forecast", "tseries", "urca", "vars", "sandwich", "FinTS", "rugarch", "rmgarch", "rmarkdown")
data.frame(package = c("R", pk), version = c(as.character(getRversion()),
                                               vapply(pk, function(p) as.character(packageVersion(p)), "")))

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# 1. DONNÉES
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

# 1.1 Lecture du cache et vérification avec quantmod

# ---- donnees ---------------------------------------------------------------
read_cache <- function(ticker) {
  f <- here("data", "raw", paste0(gsub("=", "_", ticker), ".csv"))
  d <- read.csv(f, check.names = FALSE)
  xts(d[["Adj Close"]], order.by = as.Date(d$Date))
}
tk <- cfg$data$tickers
xom <- read_cache(tk$target); xle <- read_cache(tk$sector)
# Jointure interne : seuls les jours où les deux actifs cotent (comme en Python).
prices <- merge(xom, xle, join = "inner"); colnames(prices) <- c("XOM", "XLE")
cat(nrow(prices), "jours de bourse, du", format(start(prices)), "au", format(end(prices)), "\n")

# ---- quantmod --------------------------------------------------------------
# Vérification indépendante : téléchargement direct via quantmod (le réseau peut manquer, d'où tryCatch).
end_excl <- format(as.Date(cfg$data$end) + 1)
check <- tryCatch({
  q <- getSymbols(tk$target, src = "yahoo", from = cfg$data$start, to = end_excl, auto.assign = FALSE)
  qa <- Ad(q); m <- merge(qa, xom, join = "inner")
  data.frame(`lignes quantmod` = nrow(qa), `lignes cache` = nrow(xom),
             `écart absolu max (USD)` = max(abs(m[, 1] - m[, 2])),
             `écart relatif max` = max(abs(m[, 1] / m[, 2] - 1)), check.names = FALSE)
}, error = function(e) data.frame(`quantmod indisponible` = conditionMessage(e), check.names = FALSE))
check

# 1.2 Variables dérivées et découpage 90/10

# ---- features --------------------------------------------------------------
logp <- log(prices)
ret <- 100 * diff(logp)            # log-rendements en %
vol21 <- sqrt(cfg$features$annualization) * rollapply(ret, cfg$features$realized_vol_window, sd, align = "right")
n <- nrow(prices); n_train <- floor(cfg$split$train_ratio * n)
train_idx <- index(prices)[1:n_train]
test_idx <- index(prices)[(n_train + 1):n]
cat("Train :", n_train, "jours (", format(train_idx[1]), "→", format(tail(train_idx, 1)), ")\n")
cat("Test  :", n - n_train, "jours (", format(test_idx[1]), "→", format(tail(test_idx, 1)), ")\n")
# Séries du train utilisées dans toute la suite (comme en Python : identification sur le train seulement).
L <- logp[train_idx]
r_xom <- as.numeric(na.omit(ret$XOM[train_idx]))
r_xle <- as.numeric(na.omit(ret$XLE[train_idx]))
R <- na.omit(ret[train_idx]); colnames(R) <- c("XOM_ret", "XLE_ret")

# ---- fig-prix --------------------------------------------------------------
plot.zoo(prices, main = "Prix ajustés et coupure train/test", xlab = "", col = c("steelblue", "darkorange"))

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# 2. ANALYSE EXPLORATOIRE (TRAIN)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

# 2.1 Statistiques descriptives

# ---- stats -----------------------------------------------------------------
moments <- function(x) {
  m <- mean(x); s <- sd(x); z <- (x - m)
  # Skewness et kurtosis « population » (mêmes définitions que scipy, valeurs par défaut).
  sk <- mean(z^3) / mean(z^2)^1.5; ku <- mean(z^4) / mean(z^2)^2 - 3
  c(moyenne = m, ecart_type = s, skewness = sk, exces_kurtosis = ku,
    jarque_bera = unname(jarque.bera.test(x)$statistic))
}
desc <- rbind(XOM = moments(r_xom), XLE = moments(r_xle)); round(desc, 4)

# 2.2 Autocorrélations

# ---- acf -------------------------------------------------------------------
par(mfrow = c(3, 2), mar = c(4, 4, 3, 1))
acf(as.numeric(L$XOM), lag.max = 40, main = "ACF log-prix XOM"); pacf(as.numeric(L$XOM), lag.max = 40, main = "PACF log-prix XOM")
acf(r_xom, lag.max = 40, main = "ACF rendements XOM"); pacf(r_xom, lag.max = 40, main = "PACF rendements XOM")
acf(r_xom^2, lag.max = 40, main = "ACF rendements² XOM"); pacf(r_xom^2, lag.max = 40, main = "PACF rendements² XOM")
par(mfrow = c(1, 1))   # retour à un graphe par fenêtre

# 2.3 Décomposition STL et force des composantes

# ---- stl -------------------------------------------------------------------
# Même réglage que statsmodels : fenêtre saisonnière 7, version robuste.
stl_strength <- function(x, period) {
  s <- stl(ts(as.numeric(x), frequency = period), s.window = 7, robust = TRUE)$time.series
  c(F_T = max(0, 1 - var(s[, "remainder"]) / var(s[, "trend"] + s[, "remainder"])),
    F_S = max(0, 1 - var(s[, "remainder"]) / var(s[, "seasonal"] + s[, "remainder"])))
}
strength <- rbind(`période 5` = stl_strength(L$XOM, 5), `période 252` = stl_strength(L$XOM, 252))
round(strength, 4)

# ---- fig-stl ---------------------------------------------------------------
plot(stl(ts(as.numeric(L$XOM), frequency = 5), s.window = 7, robust = TRUE), main = "STL robuste du log-prix XOM, période 5")

# 2.4 Valeurs aberrantes (IQR glissant sur les 63 jours précédents, k = 3)

# ---- outliers --------------------------------------------------------------
count_outliers <- function(x, w = cfg$features$outlier_window, k = cfg$features$outlier_iqr_k) {
  x <- as.numeric(na.omit(x))
  q1 <- rollapply(x, w, quantile, probs = 0.25, align = "right", fill = NA)
  q3 <- rollapply(x, w, quantile, probs = 0.75, align = "right", fill = NA)
  q1 <- c(NA, head(q1, -1)); q3 <- c(NA, head(q3, -1))   # décalage d'un jour : seuil calculé sur le passé
  iqr <- q3 - q1
  sum((x < q1 - k * iqr) | (x > q3 + k * iqr), na.rm = TRUE)
}
c(XOM = count_outliers(ret$XOM), XLE = count_outliers(ret$XLE))

# 2.5 Stationnarité : ADF, KPSS, Zivot-Andrews

# ---- stationnarite ---------------------------------------------------------
py <- read.csv(here("outputs", "tables", "tab29_reference_python.csv"), check.names = FALSE)
# La colonne mélange nombres et textes (dates, noms de modèles) : conversion explicite des nombres.
pyv <- setNames(suppressWarnings(as.numeric(py$valeur_python)), py$clé)
maxlag <- ceiling(12 * (n_train / 100)^(1 / 4))
adf <- function(x, type) {
  t <- ur.df(as.numeric(x), type = type, lags = maxlag, selectlags = "AIC")
  # Nombre de retards retenus = lignes de la régression de test moins constante, niveau retardé et tendance.
  c(stat = unname(t@teststat[1]), retards = nrow(t@testreg$coefficients) - 1 - (type != "none") - (type == "trend"),
    VC5 = unname(t@cval[1, "5pct"]))
}
kpss <- function(x, type, lag) {
  t <- ur.kpss(as.numeric(x), type = type, use.lag = lag)
  c(stat = unname(t@teststat), VC5 = unname(t@cval[1, "5pct"]))
}
stat_tab <- rbind(
  `ADF log-prix, constante` = adf(L$XOM, "drift"),
  `ADF log-prix, constante + tendance` = adf(L$XOM, "trend"),
  `ADF rendement, constante` = adf(r_xom, "drift"))
kpss_tab <- rbind(
  `KPSS log-prix, constante (retards Python)` = c(kpss(L$XOM, "mu", pyv[["kpss_lags_XOM_logprix_c"]]), retards = pyv[["kpss_lags_XOM_logprix_c"]]),
  `KPSS log-prix, tendance (retards Python)` = c(kpss(L$XOM, "tau", pyv[["kpss_lags_XOM_logprix_ct"]]), retards = pyv[["kpss_lags_XOM_logprix_ct"]]),
  `KPSS rendement, constante (retards Python)` = c(kpss(r_xom, "mu", pyv[["kpss_lags_XOM_rendement_c"]]), retards = pyv[["kpss_lags_XOM_rendement_c"]]),
  `KPSS log-prix, constante (règle urca « long »)` = {t <- ur.kpss(as.numeric(L$XOM), type = "mu", lags = "long"); c(stat = t@teststat, VC5 = t@cval[1, "5pct"], retards = t@lag)})
round(stat_tab, 4); round(kpss_tab, 4)

# ---- zivot -----------------------------------------------------------------
za <- function(x, model, lag) {
  t <- ur.za(as.numeric(x), model = model, lag = lag)
  c(stat = unname(t@teststat), VC5 = unname(t@cval[2]), rupture = as.numeric(index(x)[t@bpoint]))
}
za_tab <- rbind(`rupture de niveau` = za(L$XOM, "intercept", pyv[["za_lags_c"]]),
                `rupture de niveau et de pente` = za(L$XOM, "both", pyv[["za_lags_ct"]]))
data.frame(statistique = round(za_tab[, "stat"], 4), `VC 5 %` = za_tab[, "VC5"],
           `date de rupture` = as.Date(za_tab[, "rupture"]), check.names = FALSE)

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# 3. MODÉLISATION CLASSIQUE
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

# 3.1 ARIMA et SARIMA (forecast)

# ---- arima -----------------------------------------------------------------
fit_arma <- function(p, q, mean = FALSE) Arima(r_xom, order = c(p, 0, q), include.mean = mean, method = "ML")
cands <- list(`ARIMA(0,1,0)` = fit_arma(0, 0), `ARIMA(1,1,0)` = fit_arma(1, 0), `ARIMA(0,1,1)` = fit_arma(0, 1),
              `ARIMA(1,1,1)` = fit_arma(1, 1), `ARIMA(0,1,0) + dérive` = fit_arma(0, 0, TRUE), `ARIMA(3,1,2)` = fit_arma(3, 2))
arima_tab <- data.frame(`log-vraisemblance` = sapply(cands, logLik), AIC = sapply(cands, AIC), BIC = sapply(cands, BIC),
                        check.names = FALSE)
arima_tab[order(arima_tab$AIC), ]

# ---- auto-arima ------------------------------------------------------------
# Recherche exhaustive, sans approximation, d = 0 sur les rendements (d = 1 sur le log-prix, établi en §2).
auto <- lapply(c(aic = "aic", bic = "bic"), function(ic)
  auto.arima(r_xom, d = 0, D = 0, max.p = 5, max.q = 5, max.order = 5, seasonal = FALSE,
             stepwise = FALSE, approximation = FALSE, ic = ic, allowmean = TRUE, allowdrift = FALSE))
auto_lab <- sapply(auto, function(m) { o <- arimaorder(m); sprintf("ARIMA(%d,1,%d)", o[["p"]], o[["q"]]) })
auto_lab
sapply(auto, function(m) c(AIC = m$aic, BIC = m$bic, constante = "intercept" %in% names(coef(m))))

# ---- sarima ----------------------------------------------------------------
sar <- Arima(r_xom, order = c(0, 0, 0), seasonal = list(order = c(1, 0, 0), period = 5), include.mean = FALSE, method = "ML")
c(`coefficient SAR(1)[5]` = unname(coef(sar)["sar1"]), `ΔAIC vs (0,1,0)` = AIC(sar) - AIC(cands$`ARIMA(0,1,0)`))

# ---- diagnostics-arima -----------------------------------------------------
# Diagnostic complet de la marche aléatoire : Ljung-Box (ddl corrigés de p + q = 0), Jarque-Bera, ARCH-LM.
e_rw <- residuals(cands$`ARIMA(0,1,0)`)
rw_diag <- c(`Ljung-Box Q(10)` = unname(Box.test(e_rw, lag = 10, type = "Ljung-Box", fitdf = 0)$statistic),
             `Jarque-Bera` = unname(jarque.bera.test(e_rw)$statistic),
             `ARCH-LM(5)` = unname(ArchTest(e_rw, lags = 5)$statistic))
round(rw_diag, 3)
checkresiduals(cands$`ARIMA(0,1,0)`, test = FALSE)

# 3.2 VAR, causalité de Granger, cointégration (vars, urca)

# ---- var -------------------------------------------------------------------
sel <- VARselect(R, lag.max = 10, type = "const")$selection; sel
v1 <- VAR(R, p = 1, type = "const")
A1 <- Acoef(v1)[[1]]; round(A1, 4)
c(`stable (module max)` = max(roots(v1)),
  `Portmanteau ajusté h = 10` = unname(serial.test(v1, lags.pt = 10, type = "PT.adjusted")$serial$statistic))

# ---- granger ---------------------------------------------------------------
# F classique, puis Wald robuste à l'hétéroscédasticité (matrice HC3 de sandwich).
g <- function(cause, vc = NULL) causality(v1, cause = cause, vcov. = vc)$Granger$p.value[1, 1]
c(`XLE → XOM, classique` = g("XLE_ret"), `XLE → XOM, HC3` = g("XLE_ret", vcovHC(v1)),
  `XOM → XLE, classique` = g("XOM_ret"))

# ---- irf-fevd --------------------------------------------------------------
# IRF orthogonalisées et FEVD : dans vars, l'ordre de Cholesky est l'ordre des colonnes.
# On place XLE en premier (choc sectoriel → XOM le jour même), puis on inverse pour la robustesse.
v_xle_first <- VAR(R[, c("XLE_ret", "XOM_ret")], p = 1, type = "const")
v_xom_first <- VAR(R[, c("XOM_ret", "XLE_ret")], p = 1, type = "const")
irf_r <- irf(v_xle_first, impulse = "XLE_ret", response = "XOM_ret", n.ahead = 10, ortho = TRUE,
             boot = TRUE, runs = 500, ci = 0.95)
plot(irf_r, main = "Réponse de XOM à un choc XLE (ordre XLE → XOM, IC bootstrap à 95 %)")
fevd_tab <- rbind(`XLE → XOM : part de XLE dans la variance de XOM` = fevd(v_xle_first, n.ahead = 10)$XOM_ret[c(1, 5, 10), "XLE_ret"],
                  `XOM → XLE : part de XLE dans la variance de XOM` = fevd(v_xom_first, n.ahead = 10)$XOM_ret[c(1, 5, 10), "XLE_ret"])
colnames(fevd_tab) <- c("h = 1", "h = 5", "h = 10")
round(fevd_tab, 4)

# ---- cointegration ---------------------------------------------------------
# Engle-Granger : régression de long terme puis ADF sans constante sur le résidu (même procédure que statsmodels.coint).
u <- residuals(lm(as.numeric(L$XOM) ~ as.numeric(L$XLE)))
eg <- ur.df(u, type = "none", lags = maxlag, selectlags = "AIC")@teststat[1]
c(`Engle-Granger (stat.)` = eg)
# Johansen : K = retards en niveaux = retards en différences + 1. urca impose K ≥ 2.
joh <- function(K, type) {
  t <- ca.jo(coredata(L), ecdet = "none", type = type, K = K, spec = "transitory")
  unname(t@teststat[length(t@teststat)])          # dernière valeur = H0 : r = 0
}
joh_tab <- sapply(c(`k = 1 (K = 2)` = 2, `k = 6 (K = 7)` = 7, `k = 8 (K = 9)` = 9),
                  function(K) c(trace = joh(K, "trace"), lambda_max = joh(K, "eigen")))
round(joh_tab, 3)
ca.jo(coredata(L), ecdet = "none", type = "trace", K = 2, spec = "transitory")@cval

# ---- vecm ------------------------------------------------------------------
# VECM à constante restreinte, r = 1, K = 2 (k = 1) : le plus petit modèle permis par urca.
cj <- ca.jo(coredata(L), ecdet = "const", type = "trace", K = 2, spec = "transitory")
vecm <- cajorls(cj, r = 1)
beta <- vecm$beta[, 1]; alpha <- coef(vecm$rlm)["ect1", ]
speed <- sum(beta[1:2] * alpha)
round(c(beta_XLE = beta[[2]], constante = beta[[3]], alpha_XOM = alpha[[1]], alpha_XLE = alpha[[2]],
        `β'α` = speed, `demi-vie (jours)` = log(0.5) / log(1 + speed)), 5)

# 3.3 GARCH (rugarch)

# ---- garch -----------------------------------------------------------------
spec <- function(model, dist) ugarchspec(variance.model = list(model = model, garchOrder = c(1, 1)),
                                         mean.model = list(armaOrder = c(0, 0), include.mean = FALSE),
                                         distribution.model = dist)
fits <- list(garch11_n = ugarchfit(spec("sGARCH", "norm"), r_xom, solver = "hybrid"),
             garch11_t = ugarchfit(spec("sGARCH", "std"), r_xom, solver = "hybrid"),
             gjr11_t = ugarchfit(spec("gjrGARCH", "std"), r_xom, solver = "hybrid"))
garch_tab <- t(sapply(fits, function(f) {
  cf <- coef(f)
  c(llf = likelihood(f), omega = cf[["omega"]], alpha = cf[["alpha1"]],
    gamma = if ("gamma1" %in% names(cf)) cf[["gamma1"]] else NA, beta = cf[["beta1"]],
    nu = if ("shape" %in% names(cf)) cf[["shape"]] else NA, persistance = persistence(f))
}))
round(garch_tab, 4)

# ---- garch-diag ------------------------------------------------------------
gjr <- fits$gjr11_t
z <- as.numeric(residuals(gjr, standardize = TRUE)); nu <- coef(gjr)[["shape"]]
c(`Ljung-Box z (10), p` = Box.test(z, 10, "Ljung-Box")$p.value,
  `Ljung-Box z² (10), p` = Box.test(z^2, 10, "Ljung-Box")$p.value,
  `ARCH-LM(5) sur z` = unname(ArchTest(z, lags = 5)$statistic),
  `KS contre la Student, p` = ks.test(z, function(q) pdist("std", q, mu = 0, sigma = 1, shape = nu))$p.value)

# ---- fig-garch -------------------------------------------------------------
plot(xts(sigma(gjr) * sqrt(252), order.by = index(R)), main = "Volatilité conditionnelle GJR(1,1)-t (% annualisé)", col = "firebrick")

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# 4. COMPARAISON R / PYTHON
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

# ---- comparaison -----------------------------------------------------------
r_vals <- list(
  n_jours = n, n_train = n_train, n_test = n - n_train, debut_test = format(test_idx[1]),
  XOM_moyenne = desc["XOM", "moyenne"], XOM_ecart_type = desc["XOM", "ecart_type"], XOM_skewness = desc["XOM", "skewness"],
  XOM_exces_kurtosis = desc["XOM", "exces_kurtosis"], XOM_jarque_bera = desc["XOM", "jarque_bera"],
  XLE_skewness = desc["XLE", "skewness"], XLE_exces_kurtosis = desc["XLE", "exces_kurtosis"],
  XOM_nb_outliers = count_outliers(ret$XOM), XLE_nb_outliers = count_outliers(ret$XLE),
  stl_FS_p5 = strength["période 5", "F_S"], stl_FT_p5 = strength["période 5", "F_T"], stl_FT_p252 = strength["période 252", "F_T"],
  adf_stat_XOM_logprix_c = stat_tab[1, "stat"], adf_lags_XOM_logprix_c = stat_tab[1, "retards"],
  adf_stat_XOM_logprix_ct = stat_tab[2, "stat"], adf_stat_XOM_rendement_c = stat_tab[3, "stat"],
  adf_lags_XOM_rendement_c = stat_tab[3, "retards"],
  kpss_stat_XOM_logprix_c = kpss_tab[1, "stat"], kpss_stat_XOM_logprix_ct = kpss_tab[2, "stat"],
  kpss_stat_XOM_rendement_c = kpss_tab[3, "stat"],
  za_stat_c = za_tab[1, "stat"], za_stat_ct = za_tab[2, "stat"],
  za_date_c = format(as.Date(za_tab[1, "rupture"])), za_date_ct = format(as.Date(za_tab[2, "rupture"])),
  `aic_ARIMA(0,1,0)` = AIC(cands$`ARIMA(0,1,0)`), `aic_ARIMA(1,1,0)` = AIC(cands$`ARIMA(1,1,0)`),
  `aic_ARIMA(0,1,1)` = AIC(cands$`ARIMA(0,1,1)`), `aic_ARIMA(1,1,1)` = AIC(cands$`ARIMA(1,1,1)`),
  `aic_ARIMA(0,1,0) + dérive` = AIC(cands$`ARIMA(0,1,0) + dérive`), `aic_ARIMA(3,1,2)` = AIC(cands$`ARIMA(3,1,2)`),
  `llf_ARIMA(3,1,2)` = as.numeric(logLik(cands$`ARIMA(3,1,2)`)),
  `ar1_ARIMA(1,1,0)` = coef(cands$`ARIMA(1,1,0)`)[["ar1"]],
  `derive_ARIMA(0,1,0)` = coef(cands$`ARIMA(0,1,0) + dérive`)[["intercept"]],
  auto_arima_aic = auto_lab[["aic"]], auto_arima_bic = auto_lab[["bic"]],
  rw_ljungbox_10 = rw_diag[["Ljung-Box Q(10)"]], rw_jarque_bera = rw_diag[["Jarque-Bera"]], rw_archlm_5 = rw_diag[["ARCH-LM(5)"]],
  sar5_coef = coef(sar)[["sar1"]], sar5_delta_aic = AIC(sar) - AIC(cands$`ARIMA(0,1,0)`),
  var_ordre_AIC = sel[["AIC(n)"]], var_ordre_BIC = sel[["SC(n)"]], var_ordre_HQIC = sel[["HQ(n)"]], var_ordre_FPE = sel[["FPE(n)"]],
  # Acoef : ligne = équation, colonne = variable retardée (ordre XOM, XLE).
  `var1_XOM_ret_L1.XOM_ret` = A1[1, 1], `var1_XOM_ret_L1.XLE_ret` = A1[1, 2],
  `var1_XLE_ret_L1.XOM_ret` = A1[2, 1], `var1_XLE_ret_L1.XLE_ret` = A1[2, 2],
  var1_portmanteau_10 = unname(serial.test(v1, lags.pt = 10, type = "PT.adjusted")$serial$statistic),
  granger_p1_XLE_XOM_classique = g("XLE_ret"), granger_p1_XLE_XOM_HC3 = g("XLE_ret", vcovHC(v1)),
  granger_p1_XOM_XLE_classique = g("XOM_ret"),
  eg_stat_XOM_sur_XLE = eg,
  irf_xom_choc_xle_h0 = irf(v_xle_first, impulse = "XLE_ret", response = "XOM_ret", n.ahead = 10, ortho = TRUE, boot = FALSE)$irf$XLE_ret[1, "XOM_ret"],
  irf_xom_choc_xle_h1 = irf(v_xle_first, impulse = "XLE_ret", response = "XOM_ret", n.ahead = 10, ortho = TRUE, boot = FALSE)$irf$XLE_ret[2, "XOM_ret"],
  fevd_xom_part_xle_h10 = fevd(v_xle_first, n.ahead = 10)$XOM_ret[10, "XLE_ret"],
  `johansen_trace_k=1` = joh_tab["trace", 1], `johansen_lmax_k=1` = joh_tab["lambda_max", 1],
  `johansen_trace_k=6` = joh_tab["trace", 2], `johansen_lmax_k=6` = joh_tab["lambda_max", 2],
  `johansen_trace_k=8` = joh_tab["trace", 3], `johansen_lmax_k=8` = joh_tab["lambda_max", 3],
  vecm_k1_beta_XLE = beta[[2]], vecm_k1_const = beta[[3]], vecm_k1_alpha_XOM = alpha[[1]], vecm_k1_alpha_XLE = alpha[[2]],
  vecm_k1_demi_vie = log(0.5) / log(1 + speed),
  garch11_n_llf = garch_tab["garch11_n", "llf"], garch11_n_omega = garch_tab["garch11_n", "omega"],
  `garch11_n_alpha[1]` = garch_tab["garch11_n", "alpha"], `garch11_n_beta[1]` = garch_tab["garch11_n", "beta"],
  garch11_n_persistance = garch_tab["garch11_n", "persistance"],
  garch11_t_llf = garch_tab["garch11_t", "llf"], garch11_t_omega = garch_tab["garch11_t", "omega"],
  `garch11_t_alpha[1]` = garch_tab["garch11_t", "alpha"], `garch11_t_beta[1]` = garch_tab["garch11_t", "beta"],
  garch11_t_nu = garch_tab["garch11_t", "nu"], garch11_t_persistance = garch_tab["garch11_t", "persistance"],
  gjr11_t_llf = garch_tab["gjr11_t", "llf"], gjr11_t_omega = garch_tab["gjr11_t", "omega"],
  `gjr11_t_alpha[1]` = garch_tab["gjr11_t", "alpha"], `gjr11_t_gamma[1]` = garch_tab["gjr11_t", "gamma"],
  `gjr11_t_beta[1]` = garch_tab["gjr11_t", "beta"], gjr11_t_nu = garch_tab["gjr11_t", "nu"],
  gjr11_t_persistance = garch_tab["gjr11_t", "persistance"],
  gjr11_t_archlm5_z = unname(ArchTest(z, lags = 5)$statistic),
  gjr11_t_ks_p = ks.test(z, function(q) pdist("std", q, mu = 0, sigma = 1, shape = nu))$p.value)

cmp <- merge(py, data.frame(clé = names(r_vals), valeur_r = vapply(r_vals, function(v) as.character(v), "")),
             by = "clé", sort = FALSE)
num_py <- suppressWarnings(as.numeric(cmp$valeur_python)); num_r <- suppressWarnings(as.numeric(cmp$valeur_r))
cmp$`écart relatif` <- ifelse(is.na(num_py) | is.na(num_r), NA, abs(num_r - num_py) / pmax(abs(num_py), 1e-8))
cmp$verdict <- ifelse(is.na(cmp$`écart relatif`), ifelse(cmp$valeur_python == cmp$valeur_r, "identique", "DIFFÉRENT"),
               ifelse(cmp$`écart relatif` < 1e-3, "identique (< 0,1 %)",
               ifelse(cmp$`écart relatif` < 0.02, "très proche (< 2 %)", "écart notable")))
fmt <- function(v) ifelse(is.na(suppressWarnings(as.numeric(v))), v, formatC(as.numeric(v), digits = 5, format = "g"))
cmp_out <- data.frame(grandeur = cmp$description, Python = fmt(cmp$valeur_python), R = fmt(cmp$valeur_r),
                      `écart relatif` = ifelse(is.na(cmp$`écart relatif`), "", sprintf("%.2g", cmp$`écart relatif`)),
                      verdict = cmp$verdict, check.names = FALSE)
# Connexion binaire : sous Windows, une connexion texte convertit "\n" en "\r\n" même avec eol = "\n",
# ce qui ferait apparaître le fichier comme modifié dans git à chaque rendu.
con <- file(here("outputs", "tables", "tab30_comparaison_R_python.csv"), open = "wb", encoding = "UTF-8")
write.csv(cbind(clé = cmp$clé, cmp_out), con, row.names = FALSE, eol = "\n")
close(con)
table(cmp$verdict)
cmp_out

# 4.1 Vérification des écarts

# ---- verification-ecarts ---------------------------------------------------
verif <- list()
# (1) ADF : même nombre de retards (18) imposé, sans sélection.
verif$`ADF log-prix, 18 retards imposés` <- ur.df(as.numeric(L$XOM), "drift", lags = 18)@teststat[1]
# (2) Engle-Granger : même nombre de retards que statsmodels (19) imposé.
verif$`Engle-Granger, 19 retards imposés` <- ur.df(u, type = "none", lags = 19)@teststat[1]
# (3) ARIMA(3,1,2) démarré aux coefficients trouvés par Python (sans reparamétrisation, trop proche de la frontière).
f312 <- Arima(r_xom, order = c(3, 0, 2), include.mean = FALSE, method = "ML", transform.pars = FALSE,
              init = c(-1.6595, -0.8521, 0.0319, 1.6453, 0.8656))
verif$`ARIMA(3,1,2), départ Python : log-vraisemblance` <- as.numeric(logLik(f312))
verif$`ARIMA(3,1,2), départ par défaut de R : log-vraisemblance` <- as.numeric(logLik(cands$`ARIMA(3,1,2)`))
verif$`ARIMA(5,1,0), choix de auto.arima : AIC` <- AIC(Arima(r_xom, order = c(5, 0, 0), include.mean = FALSE, method = "ML"))
# (4) VARselect : ordres effectivement testés.
verif$`VARselect : plus petit ordre testé` <- min(as.numeric(colnames(VARselect(R, lag.max = 10, type = "const")$criteria)))
# (5) GARCH : vraisemblance de rugarch évaluée aux paramètres exacts de Python.
sp_fix <- ugarchspec(variance.model = list(model = "sGARCH", garchOrder = c(1, 1)),
                     mean.model = list(armaOrder = c(0, 0), include.mean = FALSE), distribution.model = "std",
                     fixed.pars = list(omega = pyv[["garch11_t_omega"]], alpha1 = pyv[["garch11_t_alpha[1]"]],
                                       beta1 = pyv[["garch11_t_beta[1]"]], shape = pyv[["garch11_t_nu"]]))
verif$`GARCH(1,1)-t aux paramètres Python, filtre rugarch : log-vraisemblance` <- likelihood(ugarchfilter(sp_fix, r_xom))
verif$`variance initiale de rugarch (moyenne des r²)` <- mean(r_xom^2)
data.frame(vérification = names(verif), valeur = round(unlist(verif), 4), row.names = NULL)

# 4.2 Explication des écarts

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# 5. SECTION 6 : VÉRIFICATION DU TEST DE DIEBOLD-MARIANO
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

# ---- diebold-mariano -------------------------------------------------------
err <- read.csv(here("outputs/tables/tab42_erreurs_test.csv"), check.names = FALSE, encoding = "UTF-8")
dm_py <- read.csv(here("outputs/tables/tab38_diebold_mariano.csv"), check.names = FALSE, encoding = "UTF-8")
base <- "Marche aléatoire (baseline)"
rows <- list()
for (m in setdiff(unique(err$modèle), base)) {
  for (h in sort(unique(err$h))) {
    e1 <- err[err$modèle == m & err$h == h, ]
    e2 <- err[err$modèle == base & err$h == h, ]
    stopifnot(identical(e1$origine, e2$origine))
    py <- dm_py[dm_py$modèle == m & dm_py$h == h, ]
    # Prévisions identiques à la baseline (GARCH de moyenne nulle) : le test n'est pas défini.
    if (all(e1$`erreur ($)` == e2$`erreur ($)`)) next
    # dm.test signale une variance négative par un avertissement, puis refait le test avec h = 1.
    r <- withCallingHandlers(
      forecast::dm.test(e1$`erreur ($)`, e2$`erreur ($)`, h = h, power = 2, alternative = "two.sided"),
      warning = function(w) invokeRestart("muffleWarning"))
    rows[[length(rows) + 1]] <- data.frame(
      modèle = m, h = h, `DM R` = unname(r$statistic), `DM Python` = py$DM,
      `p R` = r$p.value, `p Python` = py$`p-value`, check.names = FALSE)
  }
}
dm_cmp <- do.call(rbind, rows)
dm_cmp$`écart max` <- pmax(abs(dm_cmp$`DM R` - dm_cmp$`DM Python`), abs(dm_cmp$`p R` - dm_cmp$`p Python`))
con <- file(here("outputs/tables/tab43_dm_R_python.csv"), open = "wb")
write.csv(dm_cmp, con, row.names = FALSE, fileEncoding = "UTF-8", eol = "\n")
close(con)
transform(dm_cmp, `DM R` = round(`DM R`, 4), `DM Python` = round(`DM Python`, 4),
          `p R` = signif(`p R`, 4), `p Python` = signif(`p Python`, 4), `écart max` = signif(`écart max`, 2),
          check.names = FALSE)

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# 6. SECTION 7.3 : VÉRIFICATION DU DCC-GARCH (RMGARCH)
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

# ---- dcc -------------------------------------------------------------------
us <- ugarchspec(mean.model = list(armaOrder = c(0, 0), include.mean = FALSE),
                 variance.model = list(model = "gjrGARCH", garchOrder = c(1, 1)), distribution.model = "std")
dspec <- dccspec(uspec = multispec(replicate(2, us)), dccOrder = c(1, 1), distribution = "mvnorm")
dfit <- dccfit(dspec, data = R)
cf <- coef(dfit)

# Étape 2 codée en R : quasi-vraisemblance gaussienne de la corrélation, Q̄ = moyenne des z z'.
dcc_step2 <- function(z) {
  Qbar <- crossprod(z) / nrow(z)
  nll <- function(p) {
    a <- p[1]; b <- p[2]
    if (a < 0 || b < 0 || a + b >= 0.9999) return(1e10)
    Q <- Qbar; s <- 0
    for (t in seq_len(nrow(z))) {
      if (t > 1) Q <- (1 - a - b) * Qbar + a * tcrossprod(z[t - 1, ]) + b * Q
      Rt <- Q / sqrt(outer(diag(Q), diag(Q)))
      s <- s + log(det(Rt)) + drop(z[t, ] %*% solve(Rt, z[t, ])) - sum(z[t, ]^2)
    }
    0.5 * s
  }
  optim(c(0.02, 0.95), nll, method = "Nelder-Mead", control = list(reltol = 1e-12, maxit = 2000))$par
}
z_r <- as.matrix(residuals(dfit)) / as.matrix(sigma(dfit))
z_py <- as.matrix(read.csv(here("outputs/tables/tab47c_dcc_residus_train.csv")))
py <- read.csv(here("outputs/tables/tab47_dcc.csv"), check.names = FALSE, row.names = 1)
s2_r <- dcc_step2(z_r)
s2_py <- dcc_step2(z_py)
dcc_cmp <- data.frame(
  paramètre = c("a", "b", "a + b"),
  `rmgarch (étapes 1 et 2)` = c(cf["[Joint]dcca1"], cf["[Joint]dccb1"], cf["[Joint]dcca1"] + cf["[Joint]dccb1"]),
  `étape 2 en R sur les z de rmgarch` = c(s2_r, sum(s2_r)),
  `Python (étapes 1 et 2)` = c(py["a", "valeur"], py["b", "valeur"], py["persistance a + b", "valeur"]),
  `étape 2 en R sur les z de Python` = c(s2_py, sum(s2_py)),
  check.names = FALSE, row.names = NULL)
con <- file(here("outputs/tables/tab48_dcc_R_python.csv"), open = "wb")
write.csv(dcc_cmp, con, row.names = FALSE, eol = "\n")
close(con)
dcc_cmp[, -1] <- round(dcc_cmp[, -1], 5)
dcc_cmp

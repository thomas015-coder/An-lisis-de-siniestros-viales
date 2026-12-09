import os
import numpy as np
import pandas as pd
import statsmodels.formula.api as smf
from dotenv import load_dotenv
from sqlalchemy import create_engine, URL, text

from sklearn.model_selection import train_test_split, cross_val_score
from sklearn.compose import ColumnTransformer
from sklearn.pipeline import Pipeline
from sklearn.impute import SimpleImputer
from sklearn.preprocessing import OneHotEncoder, StandardScaler, FunctionTransformer
from sklearn.linear_model import LogisticRegression
from sklearn.ensemble import HistGradientBoostingClassifier
from sklearn.metrics import roc_auc_score, classification_report

seed = 42
np.random.seed(seed)

# Conexion con Mysql, y consulta con los parametros
load_dotenv()

url = URL.create(
    "mysql+pymysql",
    username="estudiante",
    password=os.getenv("MYSQL_CLAVE"),
    host="localhost",
    port=3306,
    database="analisis_siniestros_viales",
)

engine = create_engine(url)

query = text("""
    SELECT
        va.id_vehiculo_accidente AS id_siniestro,
        va.marca_vehiculo AS MARCA_VEHICULO,
        va.marca_vehiculo AS marca_agrupada,
        cv.nombre_clase AS TIPO_VEHICULO,
        cv.nombre_clase AS tipo_vehiculo,
        va.modelo_vehiculo AS MODELO_VEHICULO,
        va.edad_vehiculo AS EDAD_VEHICULO,
        va.fecha_accidente AS FECHA_ACCIDENTE,
        va.gravedad_accidente AS GRAVEDAD_ACCIDENTE,
        l.departamento AS DEPARTAMENTO_ACCIDENTE,
        l.municipio AS MUNICIPIO_ACCIDENTE
    FROM vehiculo_accidente va
    JOIN clase_vehiculo cv ON va.id_tipo = cv.id_clase
    JOIN lugar l ON va.id_lugar = l.id_lugar
""")

df = pd.read_sql(query, engine)

# Transformancion con pandas y numpy
df["es_fatal"] = np.where(df["GRAVEDAD_ACCIDENTE"] == "CON MUERTOS", 1, 0)

df["anio_accidente"] = pd.to_datetime(df["FECHA_ACCIDENTE"], errors="coerce").dt.year

modelo_num = pd.to_numeric(df["MODELO_VEHICULO"], errors="coerce")
df["anio_modelo"] = np.select(
    [
        modelo_num.between(0, 26),
        modelo_num.between(27, 99),
    ],
    [
        2000 + modelo_num,
        1900 + modelo_num,
    ],
    default=modelo_num,
)


df["antiguedad"] = df["anio_accidente"] - df["anio_modelo"]
df["antiguedad"] = df["antiguedad"].where(df["antiguedad"].between(0, 89), np.nan)

print(df["es_fatal"].value_counts(normalize=True))

df_sm = df.dropna(subset=["MARCA_VEHICULO", "TIPO_VEHICULO", "antiguedad", "es_fatal"])

# Modelo de aprendizaje automático con scikit-learn
logit = smf.logit(
    "es_fatal ~ antiguedad + C(MARCA_VEHICULO) + C(TIPO_VEHICULO)", data=df_sm
).fit()

print(logit.summary())

odds_logit = pd.DataFrame(
    {
        "variable": logit.params.index,
        "odds_ratio": np.exp(logit.params).values,
        "ic_inf": np.exp(logit.conf_int()[0]).values,
        "ic_sup": np.exp(logit.conf_int()[1]).values,
        "p_valor": logit.pvalues.values,
    }
)

# Reemplazar valores infinitos por nulos compatibles con MySQL
odds_logit = odds_logit.replace([np.inf, -np.inf], np.nan)

num = ["antiguedad"]
cat = ["MARCA_VEHICULO", "TIPO_VEHICULO"]

x = df[num + cat]
y = df["es_fatal"]

# Partición de datos de entrenamientos y prueba
X_train, X_test, y_train, y_test = train_test_split(
    x, y, test_size=0.20, random_state=seed, stratify=y
)

prep = ColumnTransformer(
    [
        (
            "num",
            Pipeline(
                [("imp", SimpleImputer(strategy="median")), ("esc", StandardScaler())]
            ),
            num,
        ),
        (
            "cat",
            Pipeline(
                [
                    ("imp", SimpleImputer(strategy="most_frequent")),
                    ("ohe", OneHotEncoder(handle_unknown="ignore")),
                ]
            ),
            cat,
        ),
    ]
)

# modelos que se comparan entre si
modelo_logit = Pipeline(
    [
        ("prep", prep),
        (
            "clf",
            LogisticRegression(
                max_iter=1000, class_weight="balanced", random_state=seed
            ),
        ),
    ]
)

modelo_hgb = Pipeline(
    [
        ("prep", prep),
        ("denso", FunctionTransformer(lambda x: x.toarray(), accept_sparse=True)),
        (
            "clf",
            HistGradientBoostingClassifier(class_weight="balanced", random_state=seed),
        ),
    ]
)

# Métrica con la cual se hara la comparativa entre los modelos
cv_logit = cross_val_score(
    modelo_logit, X_train, y_train, cv=5, scoring="roc_auc", n_jobs=-1
)
cv_hgb = cross_val_score(
    modelo_hgb, X_train, y_train, cv=5, scoring="roc_auc", n_jobs=-1
)

print(f"ROC-AUC CV Logística: {cv_logit.mean():.4f} (+/- {cv_logit.std():.4f})")
print(f"ROC-AUC CV Boosting:  {cv_hgb.mean():.4f} (+/- {cv_hgb.std():.4f})")

modelo_final = modelo_logit  # Cambia a modelo_logit si obtuvo mejor ROC-AUC
modelo_final.fit(X_train, y_train)

prob_test = modelo_final.predict_proba(X_test)[:, 1]
print("ROC-AUC en prueba:", round(roc_auc_score(y_test, prob_test), 4))
print(classification_report(y_test, modelo_final.predict(X_test)))

resultados = df.loc[
    X_test.index,
    ["id_siniestro", "tipo_vehiculo", "marca_agrupada", "antiguedad", "es_fatal"],
].copy()
resultados["prob_fatalidad"] = np.round(prob_test, 4)
resultados["riesgo_fatalidad"] = pd.cut(
    resultados["prob_fatalidad"],
    bins=[0, 0.3, 0.6, 1.0],
    labels=["bajo", "medio", "alto"],
    include_lowest=True,
)

# Reemplazar valores infinitos antes de guardar en MySQL
resultados = resultados.replace([np.inf, -np.inf], np.nan)

# Escritura de resultados en mysql
resultados.to_sql(
    "riesgo_siniestros", engine, if_exists="replace", index=False, chunksize=5000
)
odds_logit.to_sql("odds_logit", engine, if_exists="replace", index=False)

verificacion = pd.read_sql(
    text("""
        SELECT tipo_vehiculo, COUNT(*) AS n_alto
        FROM riesgo_siniestros
        WHERE riesgo_fatalidad = :r
        GROUP BY tipo_vehiculo
        ORDER BY n_alto DESC
    """),
    engine,
    params={"r": "alto"},
)
print(verificacion)

engine.dispose()

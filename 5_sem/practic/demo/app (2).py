import streamlit as st
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns
from sklearn.datasets import load_breast_cancer
from sklearn.model_selection import train_test_split, cross_validate
from sklearn.compose import ColumnTransformer
from sklearn.pipeline import Pipeline
from sklearn.impute import SimpleImputer
from sklearn.preprocessing import OneHotEncoder, StandardScaler
from sklearn.metrics import (accuracy_score, precision_score, recall_score, f1_score,
                             confusion_matrix, classification_report, roc_curve,
                             roc_auc_score, precision_recall_curve, average_precision_score)
from sklearn.dummy import DummyClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.ensemble import RandomForestClassifier, ExtraTreesClassifier, GradientBoostingClassifier, HistGradientBoostingClassifier, VotingClassifier, StackingClassifier
from sklearn.svm import SVC
from sklearn.neighbors import KNeighborsClassifier
from sklearn.tree import DecisionTreeClassifier
from sklearn.inspection import permutation_importance
from sklearn.calibration import calibration_curve
import warnings
warnings.filterwarnings("ignore")

st.set_page_config(page_title="Проект классификации", layout="wide")

PAGES = ["Обзор и данные", "Подготовка и модели", "Результаты", "Прогноз и выводы"]
if "page" not in st.session_state: st.session_state.page=PAGES[0]
if "dataset" not in st.session_state:
    b=load_breast_cancer(as_frame=True)
    df=b.frame.copy()
    df["target"]=df["target"].map({0:"malignant",1:"benign"})
    st.session_state.dataset=df
if "target" not in st.session_state: st.session_state.target=st.session_state.dataset.columns[-1]
if "trained" not in st.session_state: st.session_state.trained=False

with st.sidebar:
    st.title("Проект классификации")
    st.caption("Демонстрационное приложение")
    page=st.radio("Разделы", PAGES, index=PAGES.index(st.session_state.page))
    st.session_state.page=page
    st.divider()
    st.markdown("**Параметры проекта**")
    st.write(f"Строк в данных: {len(st.session_state.dataset):,}")
    st.write(f"Столбцов: {st.session_state.dataset.shape[1]}")
    st.write(f"Целевой столбец: {st.session_state.target}")
    if st.button("Сбросить демонстрационные данные", use_container_width=True):
        b=load_breast_cancer(as_frame=True); df=b.frame.copy()
        df["target"]=df["target"].map({0:"malignant",1:"benign"})
        st.session_state.dataset=df; st.session_state.target="target"; st.session_state.trained=False
        st.rerun()

df=st.session_state.dataset
target=st.session_state.target

def title(kicker, heading, subtitle):
    st.title(heading)
    st.write(subtitle)
    st.write("---")

def split_data(data, target_col, test_size=0.2, seed=42):
    X=data.drop(columns=[target_col]); y=data[target_col]
    strat=y if y.nunique()>1 and y.value_counts().min()>=2 else None
    return train_test_split(X,y,test_size=test_size,random_state=seed,stratify=strat)

def make_pipeline(X, model):
    nums=X.select_dtypes(include=np.number).columns.tolist()
    cats=[c for c in X.columns if c not in nums]
    num_pipe=Pipeline([("imputer",SimpleImputer(strategy="median")),("scaler",StandardScaler())])
    cat_pipe=Pipeline([("imputer",SimpleImputer(strategy="most_frequent")),
                       ("encoder",OneHotEncoder(handle_unknown="ignore"))])
    prep=ColumnTransformer([("num",num_pipe,nums),("cat",cat_pipe,cats)])
    return Pipeline([("preprocess",prep),("model",model)])

def get_results():
    if not st.session_state.trained: return None
    return st.session_state.results

if page=="Обзор и данные":
    title("01 / PROJECT OVERVIEW","Классификация данных с помощью машинного обучения",
          "Демонстрационное приложение: от загрузки таблицы до оценки и интерпретации модели.")
    st.write(f"Количество объектов: {len(df)}")
    st.write(f"Количество признаков: {df.shape[1]-1}")
    st.write(f"Количество классов: {df[target].nunique()}")
    st.subheader("Цель проекта")
    st.write("Построить модель, которая по набору признаков относит объект к одному из заданных классов, а затем проверить качество на данных, не участвовавших в обучении.")
    st.subheader("Этапы работы")
    st.subheader("Этапы работы")
    st.write("1. Загрузка и анализ данных")
    st.write("2. Подготовка признаков")
    st.write("3. Обучение моделей")
    st.write("4. Оценка качества и интерпретация")
    st.write("Для демонстрации загружен учебный набор Breast Cancer Wisconsin. Его можно заменить собственным CSV на странице «Обзор и данные».")
    st.subheader("Ключевой принцип корректного ML")
    st.write("Разделяем данные на train и test до обучения преобразований. Импутация, кодирование и масштабирование обучаются внутри Pipeline только на train — это снижает риск утечки данных.")

    st.subheader("Исследовательский анализ данных")
    title("02 / DATA EXPLORATION","Данные и исследовательский анализ",
          "Проверяем структуру таблицы, целевую переменную, пропуски и распределения.")
    upload=st.file_uploader("Загрузить собственный CSV (необязательно)",type=["csv"])
    if upload is not None:
        try:
            newdf=pd.read_csv(upload)
            st.session_state.dataset=newdf
            st.session_state.target=newdf.columns[-1]
            st.session_state.trained=False
            st.rerun()
        except Exception as e: st.error(f"Не удалось прочитать CSV: {e}")
    df=st.session_state.dataset
    target=st.selectbox("Целевая переменная",df.columns,index=list(df.columns).index(st.session_state.target))
    st.session_state.target=target
    st.write(f"Строк: {len(df)}")
    st.write(f"Столбцов: {df.shape[1]}")
    st.write(f"Пропущенных значений: {int(df.isna().sum().sum())}")
    st.subheader("Первые строки"); st.dataframe(df.head(12),use_container_width=True)
    left,right=st.columns(2)
    with left:
        st.subheader("Распределение классов")
        counts=df[target].astype(str).value_counts()
        fig,ax=plt.subplots(figsize=(6,4)); counts.plot(kind="bar",ax=ax); ax.set_xlabel("Класс"); ax.set_ylabel("Количество"); ax.tick_params(axis="x",rotation=25); st.pyplot(fig); plt.close(fig)
    with right:
        st.subheader("Доля пропусков")
        miss=(df.isna().mean()*100).sort_values(ascending=False).head(15)
        fig,ax=plt.subplots(figsize=(6,4)); miss[miss>0].plot(kind="barh",ax=ax); ax.set_xlabel("% пропусков"); st.pyplot(fig); plt.close(fig)
        if miss.max()==0: st.success("Пропусков нет.")
    st.subheader("Типы данных и статистика")
    st.dataframe(pd.DataFrame({"Тип":df.dtypes.astype(str),"Пропуски":df.isna().sum(),"Уникальных":df.nunique()}),use_container_width=True)
    nums=df.drop(columns=[target]).select_dtypes(include=np.number)
    if len(nums.columns):
        feat=st.selectbox("Числовой признак для распределения",nums.columns)
        fig,ax=plt.subplots(figsize=(9,3)); sns.histplot(nums[feat].dropna(),kde=True,ax=ax); ax.set_title(f"Распределение: {feat}"); st.pyplot(fig); plt.close(fig)
        corr=nums.corr()
        st.subheader("Корреляционная матрица")
        fig,ax=plt.subplots(figsize=(9,6)); sns.heatmap(corr,cmap="coolwarm",center=0,ax=ax); st.pyplot(fig); plt.close(fig)
    st.write("Интерпретация: перекос классов может указывать на дисбаланс; пропуски требуют обработки; корреляция показывает связь, но не доказывает причинность.")

elif page=="Подготовка и модели":
    title("03 / DATA PREPARATION","Подготовка признаков",
          "Формируем X и y, выделяем обучающую и тестовую выборки. Преобразования будут частью Pipeline.")
    target=st.selectbox("Целевая переменная",df.columns,index=list(df.columns).index(target))
    st.session_state.target=target
    test_size=st.slider("Размер тестовой выборки",0.1,0.4,0.2,0.05)
    seed=st.number_input("Random state",0,9999,42)
    Xtr,Xte,ytr,yte=split_data(df,target,test_size,seed)
    st.write(f"Обучающая выборка: {len(Xtr)} объектов")
    st.write(f"Тестовая выборка: {len(Xte)} объектов")
    st.write(f"Количество признаков: {Xtr.shape[1]}")
    st.write(f"Количество классов: {ytr.nunique()}")
    st.subheader("Состав признаков")
    n=Xtr.select_dtypes(include=np.number).columns.tolist(); cat=[c for c in Xtr.columns if c not in n]
    l,r=st.columns(2); l.write("**Числовые признаки**"); l.write(n or "Нет"); r.write("**Категориальные признаки**"); r.write(cat or "Нет")
    st.subheader("Принятая схема предобработки")
    st.code("Числовые: медиана → StandardScaler\nКатегориальные: мода → OneHotEncoder\nЗатем: классификатор",language="text")
    st.write("Все преобразования обучаются внутри Pipeline на обучающей части данных. Тестовая выборка не участвует в подборе медиан, мод и параметров кодирования.")
    st.dataframe(Xtr.head(),use_container_width=True)

    st.subheader("Обучение модели")
    title("04 / MODEL TRAINING","Обучение и сравнение моделей",
          "Выберите алгоритм и обучите единый pipeline с предобработкой.")
    target=st.selectbox("Целевая переменная",df.columns,index=list(df.columns).index(target),key="model_target")
    st.session_state.target=target
    model_names=["Логистическая регрессия","Random Forest","Extra Trees","Gradient Boosting","Decision Tree","K ближайших соседей","SVM","Dummy baseline"]
    choice=st.selectbox("Алгоритм",model_names)
    test_size=st.slider("Доля test",0.1,0.4,0.2,0.05,key="model_test")
    seed=st.number_input("Random state",0,9999,42,key="model_seed")
    class_weight=st.checkbox("Учитывать дисбаланс классов (class_weight='balanced')",value=False)
    models={
      "Логистическая регрессия":LogisticRegression(max_iter=2000,class_weight="balanced" if class_weight else None),
      "Random Forest":RandomForestClassifier(n_estimators=250,random_state=seed,class_weight="balanced" if class_weight else None),
      "Extra Trees":ExtraTreesClassifier(n_estimators=250,random_state=seed,class_weight="balanced" if class_weight else None),
      "Gradient Boosting":GradientBoostingClassifier(random_state=seed),
      "Decision Tree":DecisionTreeClassifier(max_depth=5,random_state=seed,class_weight="balanced" if class_weight else None),
      "К ближайших соседей":KNeighborsClassifier(n_neighbors=5),
      "SVM":SVC(probability=True,class_weight="balanced" if class_weight else None,random_state=seed),
      "Dummy baseline":DummyClassifier(strategy="most_frequent")
    }
    if st.button("Обучить модель",type="primary"):
        Xtr,Xte,ytr,yte=split_data(df,target,test_size,seed)
        pipe=make_pipeline(Xtr,models[choice])
        pipe.fit(Xtr,ytr)
        pred=pipe.predict(Xte)
        proba=pipe.predict_proba(Xte) if hasattr(pipe,"predict_proba") else None
        st.session_state.results={"pipe":pipe,"Xtr":Xtr,"Xte":Xte,"ytr":ytr,"yte":yte,"pred":pred,"proba":proba,"choice":choice,"target":target}
        st.session_state.trained=True
    if st.session_state.trained:
        res=get_results()
        st.write(f"Модель обучена: {res['choice']}")
        st.write("Для честного сравнения запускайте разные алгоритмы с одинаковым random state и одинаковой долей test.")
    else: st.write("После обучения откройте страницу «Результаты».")

elif page=="Результаты":
    title("05 / MODEL EVALUATION","Оценка качества классификации",
          "Метрики рассчитываются на отложенной тестовой выборке.")
    res=get_results()
    if res is None: st.warning("Сначала обучите модель на странице «Подготовка и модели».")
    else:
        yt,pred=res["yte"],res["pred"]
        avg="weighted"
        acc=accuracy_score(yt,pred); prec=precision_score(yt,pred,average=avg,zero_division=0); rec=recall_score(yt,pred,average=avg,zero_division=0); f1=f1_score(yt,pred,average=avg,zero_division=0)
        st.write(f"Accuracy: {acc:.3f}")
        st.write(f"Precision: {prec:.3f}")
        st.write(f"Recall: {rec:.3f}")
        st.write(f"F1-score: {f1:.3f}")
        st.subheader("Матрица ошибок")
        labels=sorted(pd.Series(yt).unique(),key=str)
        cm=confusion_matrix(yt,pred,labels=labels)
        fig,ax=plt.subplots(figsize=(6,4)); sns.heatmap(cm,annot=True,fmt="d",cmap="Blues",xticklabels=labels,yticklabels=labels,ax=ax); ax.set_xlabel("Предсказанный класс"); ax.set_ylabel("Истинный класс"); st.pyplot(fig); plt.close(fig)
        st.subheader("Отчёт по классам"); st.text(classification_report(yt,pred,zero_division=0))
        if res["proba"] is not None and yt.nunique()==2:
            pos=sorted(pd.Series(yt).unique(),key=str)[1]
            ybin=(pd.Series(yt).values==pos).astype(int); score=res["proba"][:,list(res["pipe"].classes_).index(pos)]
            fpr,tpr,_=roc_curve(ybin,score); auc=roc_auc_score(ybin,score)
            fig,ax=plt.subplots(figsize=(6,4)); ax.plot(fpr,tpr,label=f"ROC-AUC = {auc:.3f}"); ax.plot([0,1],[0,1],"--"); ax.set_xlabel("False Positive Rate"); ax.set_ylabel("True Positive Rate"); ax.legend(); st.pyplot(fig); plt.close(fig)
            pp,rr,_=precision_recall_curve(ybin,score); ap=average_precision_score(ybin,score)
            fig,ax=plt.subplots(figsize=(6,4)); ax.plot(rr,pp,label=f"Average precision = {ap:.3f}"); ax.set_xlabel("Recall"); ax.set_ylabel("Precision"); ax.legend(); st.pyplot(fig); plt.close(fig)
        st.caption("Accuracy — доля верных ответов. Precision — точность положительных прогнозов. Recall — доля найденных объектов положительного класса. F1 — баланс precision и recall. При дисбалансе смотрите на метрики по классам и PR-кривую.")

elif page=="Прогноз и выводы":
    title("07 / INFERENCE","Прогноз для нового объекта",
          "Введите значения исходных признаков. Pipeline сам выполнит импутацию, кодирование и масштабирование.")
    res=get_results()
    if res is None: st.warning("Сначала обучите модель на странице «Подготовка и модели».")
    else:
        Xtr=res["Xtr"]; pipe=res["pipe"]
        vals={}
        with st.form("prediction_form"):
            cols=st.columns(2)
            for i,col in enumerate(Xtr.columns):
                s=Xtr[col]
                with cols[i%2]:
                    if pd.api.types.is_numeric_dtype(s):
                        default=float(s.median()) if s.notna().any() else 0.0
                        vals[col]=st.number_input(col,value=default)
                    else:
                        opts=s.dropna().astype(str).value_counts().index.tolist()
                        vals[col]=st.selectbox(col,opts or ["Unknown"])
            submit=st.form_submit_button("Получить прогноз",type="primary")
        if submit:
            row=pd.DataFrame([vals],columns=Xtr.columns)
            pred=pipe.predict(row)[0]
            st.write(f"Предсказанный класс: **{pred}**")
            if hasattr(pipe,"predict_proba"):
                p=pipe.predict_proba(row)[0]
                st.dataframe(pd.DataFrame({"Класс":pipe.classes_,"Вероятность":p}).sort_values("Вероятность",ascending=False),use_container_width=True)

    st.subheader("Интерпретация признаков")
    with st.spinner("Вычисляем важность признаков..."):
        imp=permutation_importance(pipe,Xte,yte,n_repeats=5,random_state=42,scoring="f1_weighted")
    vals=pd.Series(imp.importances_mean,index=Xte.columns).sort_values().tail(10)
    fig,ax=plt.subplots(figsize=(8,4)); vals.plot(kind="barh",ax=ax); ax.set_xlabel("Снижение F1 после перемешивания"); st.pyplot(fig); plt.close(fig)
    st.write("Чем сильнее падает качество после перемешивания признака, тем больше модель использовала этот признак. Это не доказывает причинную связь.")
else:
    title("04","Прогноз и выводы",
          "Краткие определения основных методов и визуализаций, используемых в проекте.")
    terms=[
    ("Train / Test","Train используется для обучения; test — для однократной независимой итоговой проверки."),
    ("Pipeline","Объединяет предобработку и модель. При fit преобразования обучаются только на train."),
    ("One-Hot Encoding","Создаёт бинарные столбцы для категорий; не навязывает категориям искусственный порядок."),
    ("StandardScaler","Центрирует числовые признаки и масштабирует их по стандартному отклонению."),
    ("Accuracy","Доля правильных предсказаний среди всех объектов."),
    ("Precision","Среди объектов, названных положительными, доля действительно положительных."),
    ("Recall","Среди всех настоящих положительных объектов доля найденных моделью."),
    ("F1-score","Гармоническое среднее precision и recall."),
    ("Confusion matrix","Строки — истинные классы, столбцы — предсказанные; диагональ — верные ответы."),
    ("ROC-AUC","Способ оценить ранжирование классов при разных порогах."),
    ("PR curve","Связь precision и recall; особенно полезна при редком положительном классе."),
    ("Permutation importance","Падение качества после случайного перемешивания одного признака."),
    ("Data leakage","Попадание информации из test или будущего в процесс обучения; приводит к завышенной оценке.")
    ]
    for term,desc in terms:
        with st.expander(term): st.write(desc)
    st.warning("Это учебный шаблон. Для реального проекта дополнительно проверяйте предметный смысл признаков, стоимость ошибок, качество данных и устойчивость модели.")

import streamlit as st
import pandas as pd
import numpy as np
from sklearn.datasets import load_breast_cancer
from sklearn.model_selection import train_test_split
from sklearn.ensemble import RandomForestClassifier
from sklearn.pipeline import Pipeline
from sklearn.impute import SimpleImputer
from sklearn.preprocessing import StandardScaler
from sklearn.metrics import accuracy_score
from sklearn.compose import ColumnTransformer
from io import BytesIO

st.set_page_config(page_title='Прогнозирование с помощью ML', layout='wide')

@st.cache_resource
def train_demo_model():
    data = load_breast_cancer(as_frame=True)
    X = data.data
    y = data.target.map({0: 'malignant', 1: 'benign'})
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42, stratify=y
    )
    pipe = Pipeline([
        ('imputer', SimpleImputer(strategy='median')),
        ('scaler', StandardScaler()),
        ('model', RandomForestClassifier(n_estimators=200, random_state=42))
    ])
    pipe.fit(X_train, y_train)
    score = accuracy_score(y_test, pipe.predict(X_test))
    return pipe, X, y, score

model, X_demo, y_demo, model_accuracy = train_demo_model()
FEATURES = X_demo.columns.tolist()

if 'uploaded_result' not in st.session_state:
    st.session_state.uploaded_result = None
if 'uploaded_name' not in st.session_state:
    st.session_state.uploaded_name = None

PAGES = [
    'Главная страница',
    'Получение предсказания',
    'Загрузка файла',
    'Файл с предсказанием'
]
with st.sidebar:
    st.title('ML-приложение')
    page = st.radio('Страницы приложения', PAGES)
    st.divider()
    st.write('**Используемая модель:** Random Forest')
    st.write(f'**Точность на тестовой выборке:** {model_accuracy:.3f}')

if page == PAGES[0]:
    st.title('Прогнозирование с помощью машинного обучения')
    st.write('Добро пожаловать в демонстрационное приложение для классификации объектов.')
    st.subheader('Информация о данных')
    st.write('Для демонстрации используется набор данных Breast Cancer Wisconsin.')
    c1, c2, c3 = st.columns(3)
    c1.metric('Количество объектов', len(X_demo))
    c2.metric('Количество признаков', X_demo.shape[1])
    c3.metric('Количество классов', y_demo.nunique())
    st.write('**Классы:** malignant и benign.')
    st.write('**Цель:** по числовым характеристикам объекта определить один из двух классов.')
    st.subheader('Информация о модели машинного обучения')
    st.write('Используется алгоритм Random Forest (случайный лес). Модель обучена на демонстрационном наборе данных.')
    st.write(f'Точность модели на отложенной тестовой выборке: **{model_accuracy:.3f}**.')
    st.subheader('Как пользоваться приложением')
    st.write('1. Перейдите на страницу «Получение предсказания» и заполните признаки вручную.')
    st.write('2. Либо откройте страницу «Загрузка файла» и загрузите CSV-файл.')
    st.write('3. На странице «Файл с предсказанием» просмотрите результат и скачайте CSV.')
    with st.expander('Первые строки исходного набора данных'):
        st.dataframe(X_demo.head(), use_container_width=True)

elif page == PAGES[1]:
    st.title('Получение предсказания')
    st.write('Введите значения признаков объекта. После отправки приложение рассчитает класс и вероятности.')
    values = {}
    with st.form('manual_prediction'):
        left, right = st.columns(2)
        for i, feature in enumerate(FEATURES):
            median = float(X_demo[feature].median())
            with (left if i % 2 == 0 else right):
                values[feature] = st.number_input(feature, value=median, format='%.5f')
        submitted = st.form_submit_button('Получить предсказание')
    if submitted:
        row = pd.DataFrame([values], columns=FEATURES)
        prediction = model.predict(row)[0]
        probabilities = model.predict_proba(row)[0]
        st.subheader('Результат предсказания')
        st.write(f'Предсказанный класс: **{prediction}**')
        st.dataframe(pd.DataFrame({'Класс': model.classes_, 'Вероятность': probabilities}), use_container_width=True)

elif page == PAGES[2]:
    st.title('Загрузка файла для получения предсказания')
    st.write('Загрузите CSV-файл, содержащий признаки объектов. Названия столбцов должны соответствовать признакам обучающего набора.')
    st.write(f'Ожидается {len(FEATURES)} признаков.')
    uploaded = st.file_uploader('Выберите CSV-файл', type=['csv'])
    if uploaded is not None:
        try:
            incoming = pd.read_csv(uploaded)
            st.subheader('Предварительный просмотр загруженного файла')
            st.write(f'Строк: {len(incoming)}. Столбцов: {len(incoming.columns)}.')
            st.dataframe(incoming.head(10), use_container_width=True)
            missing = [c for c in FEATURES if c not in incoming.columns]
            extra = [c for c in incoming.columns if c not in FEATURES]
            if missing:
                st.error('В файле отсутствуют обязательные признаки: ' + ', '.join(missing))
            elif extra:
                st.warning('Лишние столбцы будут проигнорированы: ' + ', '.join(extra))
                if st.button('Выполнить предсказание для файла'):
                    result = incoming[FEATURES].copy()
                    result['prediction'] = model.predict(result)
                    probs = model.predict_proba(incoming[FEATURES])
                    result['prediction_probability'] = probs.max(axis=1)
                    st.session_state.uploaded_result = result
                    st.session_state.uploaded_name = uploaded.name
                    st.success('Предсказания рассчитаны. Перейдите на страницу «Файл с предсказанием».')
            else:
                if st.button('Выполнить предсказание для файла'):
                    result = incoming[FEATURES].copy()
                    result['prediction'] = model.predict(result)
                    probs = model.predict_proba(incoming[FEATURES])
                    result['prediction_probability'] = probs.max(axis=1)
                    st.session_state.uploaded_result = result
                    st.session_state.uploaded_name = uploaded.name
                    st.success('Предсказания рассчитаны. Перейдите на страницу «Файл с предсказанием».')
        except Exception as e:
            st.error(f'Не удалось обработать файл: {e}')
    with st.expander('Скачать пример файла для проверки'):
        example = X_demo.head(5).to_csv(index=False).encode('utf-8-sig')
        st.download_button('Скачать пример CSV', example, 'example_for_prediction.csv', 'text/csv')

elif page == PAGES[3]:
    st.title('Файл с предсказанием модели')
    if st.session_state.uploaded_result is None:
        st.warning('Сначала загрузите CSV-файл и выполните предсказание на предыдущей странице.')
    else:
        result = st.session_state.uploaded_result
        st.write(f'Исходный файл: **{st.session_state.uploaded_name}**')
        st.write(f'Количество обработанных объектов: **{len(result)}**')
        st.write('В таблицу добавлены столбцы prediction и prediction_probability.')
        st.dataframe(result, use_container_width=True)
        csv_bytes = result.to_csv(index=False).encode('utf-8-sig')
        st.download_button('Скачать файл с предсказаниями', csv_bytes, 'predictions.csv', 'text/csv')
        st.subheader('Распределение предсказанных классов')
        st.bar_chart(result['prediction'].value_counts())

import pandas as pd
from sqlalchemy import create_engine, text

engine = create_engine('postgresql://postgres:ПАРОЛЬ@localhost:5432/sql_lab1')

df = pd.read_excel('customers.xlsx')
df = df.where(pd.notnull(df), None)

with engine.connect() as conn:
    conn.execute(text("TRUNCATE TABLE customers_staging"))
    conn.commit()
    df.to_sql('customers_staging', engine, if_exists='append', index=False)
    conn.commit()

print("✅ customers_staging загружен")
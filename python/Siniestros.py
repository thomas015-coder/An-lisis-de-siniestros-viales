import os

from dotenv import load_dotenv
from sqlalchemy import create_engine, URL, text

load_dotenv()

url = URL.create(
    "mysql+pymysql",
    username="estudiante",
    password=os.getenv("MYSQL_CLAVE"),
    host="localhost",
    port=3306,
    database="curso_r",
)

engine = create_engine(url)

with engine.connect() as con:
    print(con.execute(text("SELECT VERSION()")).scalar())

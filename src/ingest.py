import duckdb
from pathlib import Path

# creating a duckdb file at the respective location
db_path = Path('E:/Codes/Projects/homecredit-scorecard/data/preprocessed/home_credit.duckdb')
db_path.parent.mkdir(parents= True, exist_ok= True)

# connecting to database
con = duckdb.connect(str(db_path))
# to get csv file paths .glob
for file in Path('E:/Codes/Projects/homecredit-scorecard/data/raw').glob('*.csv'):
    #to get file name 
    table = file.stem
    # creating a new database table for our work by writting sql query as shown below
    con.execute(f"""
                    CREATE OR REPLACE TABLE {table} AS SELECT * FROM read_csv_auto('{file}')
""")
    row_count = con.execute(f"""
                                SELECT COUNT(*) FROM {table}
""").fetchone()[0]
    print(f'no.of rows in {table} is: {row_count}')
con.close()
    
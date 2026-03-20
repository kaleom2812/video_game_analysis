/* ============================================================
   VIDEO GAME ANALYSIS PROJECT
   DATABASE IMPLEMENTATION SCRIPT (FULLY COMMENTED)

   This script performs:
   1. Data import
   2. Normalization (3NF)
   3. Relationship mapping
   4. Fact table creation
   5. Data integrity validation
   6. BI tool access verification

   Database Type: Relational Data Warehouse (Star Schema)
   ============================================================ */

---------------------------------------------------------------
-- STEP 0 : SELECT DATABASE & ENABLE CSV IMPORT
---------------------------------------------------------------

-- Use the project database
USE video_game_analysis;

-- Check if MySQL allows local file import
SHOW VARIABLES LIKE 'local_infile';

-- Enable CSV loading capability (required for LOAD DATA LOCAL INFILE)
SET GLOBAL local_infile = 1;



---------------------------------------------------------------
-- STEP 1 : IMPORT MAIN GAME METADATA (CORE ENTITY TABLE)
---------------------------------------------------------------

/*
The games table stores the primary information about each game:
- Title & cleaned title (used as matching key)
- User rating
- Engagement metrics (plays, playing, wishlist, backlog)
- Review counts
- Release date

This acts as the CENTRAL TABLE to which all other tables connect.
*/

LOAD DATA LOCAL INFILE 
'C:/Users/omkal/OneDrive/Desktop/vid_game_da/games.csv'
INTO TABLE games
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(clean_title, title, rating, plays, playing, backlogs, wishlist,
 times_listed, num_reviews, release_date);



---------------------------------------------------------------
-- STEP 2 : GENRE NORMALIZATION (MANY-TO-MANY RELATIONSHIP)
---------------------------------------------------------------

/*
Problem:
A single game can belong to multiple genres.
If stored directly → causes redundancy & violates 1NF/2NF.

Solution:
Create:
1. genres table (dimension)
2. game_genres bridge table
*/

-- Temporary staging table
CREATE TABLE temp_game_genres (
    clean_title VARCHAR(255),
    genre VARCHAR(100)
);

-- Insert unique genres only (dimension table)
INSERT INTO genres (genre_name)
SELECT DISTINCT genre
FROM temp_game_genres
WHERE genre IS NOT NULL;

-- Map games to genres (bridge table)
INSERT INTO game_genres (game_id, genre_id)
SELECT g.game_id, ge.genre_id
FROM temp_game_genres t
JOIN games g ON t.clean_title = g.clean_title
JOIN genres ge ON t.genre = ge.genre_name;

-- Verification queries
SELECT * FROM game_genres LIMIT 10;

SELECT g.title, ge.genre_name
FROM game_genres gg
JOIN games g ON gg.game_id = g.game_id
JOIN genres ge ON gg.genre_id = ge.genre_id
LIMIT 20;



---------------------------------------------------------------
-- STEP 3 : DEVELOPER NORMALIZATION (MANY-TO-MANY)
---------------------------------------------------------------

/*
Same normalization logic:
One game can have multiple developers
One developer can develop multiple games
*/

-- Temporary staging table
CREATE TABLE temp_game_developers (
    clean_title VARCHAR(255),
    developer VARCHAR(255)
);

-- Create developer dimension
INSERT INTO developers (developer_name)
SELECT DISTINCT developer
FROM temp_game_developers
WHERE developer IS NOT NULL;

-- Bridge table mapping
INSERT INTO game_developers (game_id, developer_id)
SELECT g.game_id, d.developer_id
FROM temp_game_developers t
JOIN games g ON t.clean_title = g.clean_title
JOIN developers d ON t.developer = d.developer_name;

-- Remove staging tables after mapping
DROP TABLE temp_game_genres;
DROP TABLE temp_game_developers;

-- Integrity checks
SELECT COUNT(*) FROM game_genres;
SELECT COUNT(*) FROM game_developers;
SELECT COUNT(*) FROM genres;
SELECT COUNT(*) FROM developers;



---------------------------------------------------------------
-- STEP 4 : SALES FACT TABLE CREATION
---------------------------------------------------------------

/*
Sales dataset is the FACT TABLE because it stores measurable metrics:
- Regional sales
- Global revenue
- Platform & publisher
- Year

It links to the games table using game_id
*/

-- Temporary staging table
CREATE TABLE temp_sales (
    clean_title VARCHAR(255),
    platform VARCHAR(100),
    publisher VARCHAR(255),
    year INT,
    na_sales DECIMAL(10,2),
    eu_sales DECIMAL(10,2),
    jp_sales DECIMAL(10,2),
    other_sales DECIMAL(10,2),
    global_sales DECIMAL(10,2)
);

SELECT COUNT(*) FROM temp_sales;

-- Insert into final fact table using clean_title matching
INSERT INTO sales (
    game_id,
    platform,
    publisher,
    year,
    na_sales,
    eu_sales,
    jp_sales,
    other_sales,
    global_sales
)
SELECT 
    g.game_id,
    t.platform,
    t.publisher,
    t.year,
    t.na_sales,
    t.eu_sales,
    t.jp_sales,
    t.other_sales,
    t.global_sales
FROM temp_sales t
JOIN games g 
    ON t.clean_title = g.clean_title;

-- Confirm insertion
SELECT COUNT(*) FROM sales;

-- Detect unmatched records
SELECT *
FROM sales s
LEFT JOIN games g ON s.game_id = g.game_id
WHERE g.game_id IS NULL;

-- Remove staging table
DROP TABLE temp_sales;

-- Sample joined dataset (final warehouse view)
SELECT g.title, s.platform, s.global_sales
FROM sales s
JOIN games g ON s.game_id = g.game_id
LIMIT 20;



---------------------------------------------------------------
-- STEP 5 : POWER BI ACCESS VALIDATION
---------------------------------------------------------------

/*
These queries confirm that the reporting tool user
has permission to access the database.
*/

SELECT user, host FROM mysql.user;

SHOW GRANTS FOR 'powerbi'@'localhost';



/* ============================================================
   FINAL RESULT

   The database now follows a STAR SCHEMA:

   FACT TABLE:
       sales

   DIMENSION TABLES:
       games
       genres
       developers

   BRIDGE TABLES:
       game_genres
       game_developers

   This structure supports efficient BI analytics and prevents
   redundancy, ensuring normalization up to 3NF.

   The database is now ready for Power BI visualization.
   ============================================================ */

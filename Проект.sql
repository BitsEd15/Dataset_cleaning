-- data cleaning
-- Создаю бд. Импортирую датасет. Очищаю данные 

select *
from layoffs
limit 10;

-- шаг 1. Убрать дубликаты
-- шаг 2. Стандартизировать данные
-- шаг 3. Null и пустые значения
-- шаг 4. Убрать ненужные поля, если это нужно 

/*
первый шаг в очистке данных (data cleaning). Создают "staging"-таблицу — черновую копию, чтобы:
не трогать оригинальные сырые данные
работать с копией: удалять дубликаты, чистить пробелы, менять типы, заполнять NULL-ы
если что-то пойдёт не так — всегда можно откатиться к исходной таблице
*/
create table layoffs_staging
like layoffs; -- копирует столбцы как в таблице

select *
from layoffs_staging;

insert into layoffs_staging
select * 
from layoffs;

-- Убираю дубликаты

with duplicate_cte as
(
select *, 
row_number() over(PARTITION BY company, location, industry, total_laid_off, percentage_laid_off, `date`, stage, funds_raised, country) AS row_num
from layoffs_staging
)
select *
from duplicate_cte
where row_num>1;

-- проверка дубликата
-- select *
-- from layoffs_staging
-- where company = 'Beyond Meat';

-- copy to clipboard -> create statement->
CREATE TABLE `layoffs_staging2` (
  `company` text,
  `location` text,
  `total_laid_off` text,
  `date` text,
  `percentage_laid_off` text,
  `industry` text,
  `source` text,
  `stage` text,
  `funds_raised` text,
  `country` text,
  `date_added` text,
  `row_num` int
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

select *
from layoffs_staging2;

insert into layoffs_staging2
select *, 
row_number() over(PARTITION BY company, location, industry, total_laid_off, percentage_laid_off, `date`, stage, funds_raised, country) AS row_num
from layoffs_staging;

select *
from layoffs_staging2
where row_num>1;

delete
from layoffs_staging2
where row_num>1; -- удаление дублирующихся строк


-- Стандартизация данных
select company,trim(company)
from layoffs_staging2;

update layoffs_staging2
set company = trim(company);

select distinct industry
from layoffs_staging2
order by 1;

select * 
from layoffs_staging2
where industry = '' 
order by 1;

select * 
from layoffs_staging2
where company in ('Appsmith', 'Eyeo')
order by 1;

update layoffs_staging2
set industry = 'Data'
where company in ('Appsmith', 'Eyeo');

select distinct country 
from layoffs_staging2
order by 1;

select *
from layoffs_staging2
where country = '' or country like '%.'
order by country;

update layoffs_staging2
set country = trim(trailing '.' from country)
where country like '%.';

select *
from layoffs_staging2
where company in ('Fit Analytics', 'Ludia')
order by country;

update layoffs_staging2
set country = null
where trim(country) = '';

update layoffs_staging2
set country = 'Germany'
where company = 'Fit Analytics' and country is null;

update layoffs_staging2
set country = 'Canada'
where company = 'Ludia' and country is null;

-- столбец date является текстовым. Для дальнейшей его обработки его поменяю
select `date`
from layoffs_staging2;

update layoffs_staging2
set `date` = DATE_FORMAT(
           STR_TO_DATE(trim(`date`), '%m/%d/%Y'),
           '%d.%m.%Y'); -- пока что, колонка date будет все равно в формате текста
           
-- Нужно поменять тип данных в самой таблцие. Но я делаю это на промежуточной таблице
alter table layoffs_staging2
modify column `date` DATE; -- с русской датой, к сожалению не прошло 

update layoffs_staging2 set `date` = STR_TO_DATE(trim(`date`), '%d.%m.%Y');

alter table layoffs_staging2
modify column `date` DATE; -- ок

select `date`
from layoffs_staging2;

select * from layoffs_staging2;


-- Шаг 3 null и пустые значения
-- поле total_laid_off
select * from layoffs_staging2 where total_laid_off is null and percentage_laid_off IS NULL; -- нет null

select * from layoffs_staging2;

select *
from layoffs_staging2
where company IS NULL 
   OR industry IS NULL 
   OR location IS NULL 
   OR `date` IS NULL 
   OR stage IS NULL 
   OR country IS NULL 
   OR funds_raised IS NULL; -- null вообще нет

select t1.company, t1.location,t1.stage, t2.stage
from layoffs_staging2 t1
join layoffs_staging2 t2
	on t1.company = t2.company and t1.location = t2.location and t1.country = t2.country
where (t1.stage is null or t1.stage = '')
and (t2.stage is not null and t2.stage !=''); 

update	layoffs_staging2 t1
join layoffs_staging2 t2
	on t1.company = t2.company and t1.location = t2.location and t1.country = t2.country
set t1.stage = t2.stage
where (t1.stage is null or t1.stage = '')
and (t2.stage is not null and t2.stage !=''); -- с помошью запроса с внутренним соединением заполнил пустые ячейки в staging

Select *
from layoffs_staging2
where stage is null or stage = '';


-- шаг 4 убираю ненужны строки и поля
select *
from layoffs_staging2
where (total_laid_off is null or total_laid_off = '') and (percentage_laid_off is null or percentage_laid_off = '');
-- т.к. тут пустые ячейки с этими данными, работать с этими данными считаю бессмысленным, поэтому можно удалить их

select count(*)
from layoffs_staging2
where (total_laid_off is null or total_laid_off = '') and (percentage_laid_off is null or percentage_laid_off = '');

delete
from layoffs_staging2
where (total_laid_off is null or total_laid_off = '') 
and (percentage_laid_off is null or percentage_laid_off = ''); -- данные удалены


select *
from layoffs_staging2;

-- Нужно избавиться от ненужных полей
alter table layoffs_staging2
drop column row_num;

-- Еще раз решил проверить дубликаты
select *, 
row_number() over(PARTITION BY company, location, industry, total_laid_off, percentage_laid_off, `date`, stage,country) AS row_num
from layoffs_staging2;


select *
from(
select *, 
row_number() over(PARTITION BY company, location, industry, total_laid_off, percentage_laid_off, `date`, stage, country) AS row_num
from layoffs_staging2
) as t1
where row_num = 2;

select * 
from layoffs_staging2
where company = 'FNZ';

CREATE TABLE `layoffs_staging3` (
  `company` text,
  `location` text,
  `total_laid_off` text,
  `date` date DEFAULT NULL,
  `percentage_laid_off` text,
  `industry` text,
  `source` text,
  `stage` text,
  `funds_raised` text,
  `country` text,
  `date_added` text,
  `row` int
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- insert into layoffs_staging3
-- select *, 
-- row_number() over(PARTITION BY company, location, industry, total_laid_off, percentage_laid_off, `date`, stage,country) AS row
-- from layoffs_staging2;

drop table `layoffs_staging3`;
CREATE TABLE `layoffs_staging3` (
  `company` text,
  `location` text,
  `total_laid_off` text,
  `date` date DEFAULT NULL,
  `percentage_laid_off` text,
  `industry` text,
  `source` text,
  `stage` text,
  `funds_raised` text,
  `country` text,
  `date_added` text,
  `row_num` int
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

insert into layoffs_staging3
select *, 
row_number() over(PARTITION BY company, location, industry, total_laid_off, percentage_laid_off, `date`, stage,country) AS row_num
from layoffs_staging2;

delete
from layoffs_staging3
where row_num = 2;

select *
from layoffs_staging3;

alter table layoffs_staging3
drop column row_num;

-- забыл преобразовать total_laid_off и percentage_laid_off типы данных 
select *
from layoffs_staging3
where total_laid_off is null;
-- сначала преобразую пустые ячейки в нули, чтобы потом не было проблем с занижением среднего
update layoffs_staging3
set total_laid_off = null 
where trim(total_laid_off) = '';

update layoffs_staging3
set percentage_laid_off = null 
where trim(percentage_laid_off) = '';

select *
from layoffs_staging3
where company = '0G';

alter table layoffs_staging3
modify column total_laid_off int;

alter table layoffs_staging3
modify column percentage_laid_off decimal(5,4);

alter table layoffs_staging3 
add column total_employees_aprox int; -- хочу попытаться как то посчитать количество сотрудников;

update layoffs_staging3
set total_employees_aprox = ROUND(total_laid_off / NULLIF(percentage_laid_off, 0), 0)
where total_laid_off is not null
  and percentage_laid_off is not null
  and percentage_laid_off != 0;

select *
from layoffs_staging3
limit 15;

-- на данном этапе, считаю, что очистка данных завершена, можно приступать к следующему этапу. 
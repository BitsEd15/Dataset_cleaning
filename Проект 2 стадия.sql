-- предварительный анализ данных

select *
from layoffs_staging3
order by total_laid_off desc;

select max(total_laid_off), max(percentage_laid_off)
from layoffs_staging3;
-- максимальное количество уволенных, и 100% сотрудников компании уволено. Что позволяет предположить, что вся компания прекратила существование
 
-- Проверю вообще, какие компании уволили всех сотрудников
select *
from layoffs_staging3
where percentage_laid_off = 1;
 
-- Посчитаю, сколько таких компаний 
select count(*)
from layoffs_staging3
where percentage_laid_off = 1; -- всего 381 компания из датасета

select company, sum(total_laid_off) as sum_of_laid_off
from layoffs_staging3
group by company
order by sum_of_laid_off desc; -- здесь видна сумма по компаниям, которые уволили своих сотрудников, в порядке убывания 

select year(`date`) as `year`, company, sum(total_laid_off) as sum_of_laid_off
from layoffs_staging3
group by year(`date`), company
order by `year` asc, sum_of_laid_off desc; -- здесь видна сумма по годам и компаниям, которые уволили своих сотрудников, отсортирована по полям

select min(`date`), max(`date`)
from layoffs_staging3; -- мин и макс даты увольнений

select industry, sum(total_laid_off) as sum_of_laid_off
from layoffs_staging3
group by industry
order by sum_of_laid_off desc; -- смотрю, какая отрасль больше всего пострадала от увольнений

select country, sum(total_laid_off) as sum_of_laid_off
from layoffs_staging3
group by country
order by sum_of_laid_off desc; -- группировка по странам

select year(`date`), sum(total_laid_off)
from layoffs_staging2
group by year(`date`)
order by 2 desc; -- смотрю, какой год лидировал по увольнениям. 

select stage, sum(total_laid_off) as sum_of_laid_off
from layoffs_staging3
group by stage
order by sum_of_laid_off desc; -- смотрю, на какой стадии развития компании происходят в основном увольнения. 

select *
from layoffs_staging3;
  
-- Нарастающий итог 

select year(`date`) as `year`, month(`date`) as `month`, sum(total_laid_off)
from layoffs_staging3
where year(`date`) is not null or month(`date`) is not null
group by year(`date`), month(`date`)
order by `year`, `month`;

with running_total as 
(
select year(`date`) as `year`, month(`date`) as `month`, sum(total_laid_off) as `fired`
from layoffs_staging3
where year(`date`) is not null or month(`date`) is not null
group by year(`date`), month(`date`)
order by `year`, `month`
)
select `year`, `month`, fired, sum(fired) over( order by `year`, `month`) as run_total
from running_total; -- в поле run_total показан накопительный итог по годам и месяцам

select year(`date`) as `year`, company, sum(total_laid_off) as fired
from layoffs_staging3
group by company, `date`
having sum(total_laid_off) is not null
order by `year`, fired desc;

with company_year as 
(
select year(`date`) as `year`, company, sum(total_laid_off) as fired
from layoffs_staging3
group by company, year(`date`)
having sum(total_laid_off) is not null
order by `year`, fired desc
), company_year_rank as
(
select *, dense_rank() over(partition by `year` order by fired desc) as ranking
from company_year
)
select *
from company_year_rank
where ranking <= 5
order by `year`, ranking; -- вычислил топ 5 компаний по количеству уволенных сотрудников в каждом году.
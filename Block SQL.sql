create database Customer_transactions;
set sql_safe_updates = 0;
update customers set Gender = NULL where Gender = '';
alter table customers modify Age int null;

select * from customers
create table transactions
(date_new date,
Id_check int,
Id_client int,
Count_products decimal(10,3),
Sum_payments decimal(10,2));

load data infile 'C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\transactions_info1.csv'
into table transactions
fields terminated by ';'
lines terminated by '\n'
ignore 1 rows;

select * from customers
select * from transactions
-- 1. список клиентов с непрерывной историей за год, то есть каждый месяц на регулярной основе без пропусков за указанный годовой период, 
-- средний чек за период с 01.06.2015 по 01.06.2016, 
-- средняя сумма покупок за месяц, количество всех операций по клиенту за период;информацию в разрезе месяцев:
select 
    t.Id_client,
    count(distinct date_format(t.date_new, '%Y-%m')) as active_month,
    count(distinct t.Id_check) as total_operations,
    round(avg(t.Sum_payments), 2) as avg_check,
    round(sum(t.Sum_payments) / 12, 2) as avg_monthly_spend
from transactions t
where t.date_new >= '2015-06-01'
and t.date_new < '2016-06-01'
group by t.Id_client
having count(distinct date_format(t.date_new, '%Y-%m')) = 12;

-- 2. средняя сумма чека в месяц; 
select 
    date_format(date_new, '%Y-%m') as month,
    round(avg(Sum_payments), 2) as avg_check
from transactions
group by month
order by month;

-- среднее количество операций в месяц; 
select 
    round(avg(operations_count), 2) as avg_operations
from
(
    select 
        date_format(date_new, '%Y-%m') as month,
        count(*) as operations_count
    from transactions
    where date_new >= '2015-06-01'
      and date_new < '2016-06-01'
    group by month
) t;
-- среднее количество клиентов, которые совершали операции;
select 
    round(avg(clients_count), 2) as avg_clients
from
(
    select 
        date_format(date_new, '%Y-%m') as month,
        count(distinct Id_client) as clients_count
    from transactions
    where date_new >= '2015-06-01'
      and date_new < '2016-06-01'
    group by month
) t;
-- долю от общего количества операций за год и долю в месяц от общей суммы операций;
select 
    date_format(date_new, '%Y-%m') as month,
    count(*) as operations_month,
    round(
        count(*) * 100.0 /
        (select count(*) from transactions
         where date_new >= '2015-06-01'
         and date_new < '2016-06-01'),
        2
    ) as operations_share_percent
from transactions
where date_new >= '2015-06-01'
and date_new < '2016-06-01'
group by month
order by month;

--  и долю в месяц от общей суммы операций
select 
    date_format(date_new, '%Y-%m') as month,
    sum(Sum_payments) AS month_sum,
    round()(
        sum(Sum_payments) * 100.0 /
        (
            select sum(Sum_payments)
            from transactions
            where date_new >= '2015-06-01'
            and date_new < '2016-06-01'
        ),
        2
    ) as sum_share_percent
from transactions
where date_new >= '2015-06-01'
and date_new < '2016-06-01'
group by month
order by month;

-- вывести % соотношение M/F/NA в каждом месяце с их долей затрат
select
    date_format(t.date_new, '%Y-%m') as month,
    coalesce(c.Gender, 'NA') as gender,
    count(distinct t.Id_client) as clients_count,
    round(
        count(distinct t.Id_client) * 100.0 /
        sum(count(distinct t.Id_client)) over(partition by date_format(t.date_new, '%Y-%m')),
        2
    ) as gender_percent,
    round(sum(t.Sum_payments), 2) as total_spent,
    round(
        sum(t.Sum_payments) * 100.0 /
        sum(sum(t.Sum_payments)) over(partition by DATE_FORMAT(t.date_new, '%Y-%m')),
        2
    ) as spending_share_percent
from transactions t
left join customers c
on t.Id_client = c.Id_client
group by month, gender
order by month, gender;

-- возрастные группы клиентов с шагом 10 лет и отдельно клиентов, 
-- у которых нет данной информации, с параметрами сумма и количество операций за весь период
select 
    case
        when c.Age is null then 'NA'
        esle concat(floor(c.Age / 10) * 10, '-', floor(c.Age / 10) * 10 + 9)
    end as age_group,
    count(*) as operations_count,
    round(sum(t.Sum_payments), 2) as total_sum
from transactions t
left join customers c
on t.Id_client = c.Id_client
where t.date_new >= '2015-06-01'
and t.date_new < '2016-06-01'
group by age_group
order by age_group;

-- и поквартально - средние показатели и %
select 
    concat(year(t.date_new), '-Q', quarter(t.date_new)) as quarter,
    case
        when c.Age is null then 'NA'
        else concat(floor(c.Age / 10) * 10, '-', floor(c.Age / 10) * 10 + 9)
    end as age_group,
    count(*) as operations_count,
    round(avg(t.Sum_payments), 2) as avg_check,
    round(sum(t.Sum_payments), 2) as total_sum,
    round(
        sum(t.Sum_payments) * 100.0 /
        sum(sum(t.Sum_payments)) over (
            partition by concat(year(t.date_new), '-Q', quarter(t.date_new))
        ),
        2
    ) as percent_of_quarter
from transactions t
left join customers c
on t.Id_client = c.Id_client
where t.date_new >= '2015-06-01'
and t.date_new < '2016-06-01'
group by quarter, age_group
order by quarter, age_group;






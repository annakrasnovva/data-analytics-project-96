-- 1. проверка наличия >1 лида на каждое посещение
select
    visitor_id,
    count(lead_id)
from leads
group by 1
having count(lead_id) > 1;
-- результат 0 строк


-- 2. проверка наличия дубликатов
with last_visits as (
    select
        s.visitor_id,
        max(s.visit_date) as max_visit_date
    from sessions as s
    where s.medium != 'organic'
    group by 1
),

duplicates as (
select
    lv.*
from last_visits lv
join sessions as s
    on lv.visitor_id = s.visitor_id and lv.max_visit_date = s.visit_date
group by 1, 2
having count(*) > 1
)

select
    count (*) as duplicates_count
from duplicates;
-- результат 21 посетитель, у каждого из которых по 2 визита с одинаковым макс. временем
-- и одинаковыми source, medium, campaign


-- 3. проверка наличия платного визита после создания лида
with last_visits as (
    select
        s.visitor_id,
        max(s.visit_date) as max_visit_date
    from sessions as s
    where s.medium != 'organic'
    group by 1
)

select
    count (*)
from last_visits lv
join leads l
  using (visitor_id)
where lv.max_visit_date > l.created_at
;
--результат 41 посетитель


-- 4. проверка наличия платного визита ДО создания лида из 41 посетителя
with last_visits as (
    select
        s.visitor_id,
        max(s.visit_date) as max_visit_date
    from sessions as s
    where s.medium != 'organic'
    group by 1
)

select
    count (distinct (lead_id))
from last_visits lv
join leads l
  using (visitor_id)
join sessions s
  on lv.visitor_id = s.visitor_id
where lv.max_visit_date > l.created_at
    and s.visit_date <= l.created_at
    and s.medium != 'organic'
;
--результат 24 лида


-- 5. проверка на разные источники самого последнего визита и лида
-- самые последние визиты
with last_visits as (
    select distinct on (visitor_id)
        s.visitor_id,
        s.visit_date,
        s.source,
        s.medium,
        s.campaign
    from sessions as s
    where s.medium != 'organic'
    order by 1, 2 desc
),
-- самые последние визиты ПЕРЕД лидом
last_lead_visits as (
    select distinct on (visitor_id)
        s.visitor_id,
        s.visit_date,
        s.source,
        s.medium,
        s.campaign,
        l.lead_id,
        l.created_at,
        l.amount,
        l.closing_reason,
        l.status_id
    from sessions as s
    join leads l
      using (visitor_id)
    where s.medium != 'organic'
        and s.visit_date <= l.created_at
    order by 1, 2 desc
)

select
    *
from last_visits lv
join last_lead_visits llv
  using (visitor_id)
where (lv.source, lv.medium, lv.campaign) is distinct from (llv.source, llv.medium, llv.campaign)
order by lv.visitor_id, lv.visit_date
;
-- результат 16 строк


-- 6. проверка наличия выручки с неуспешных сделок
select
    *
from leads
where (status_id is distinct from 142
    or closing_reason is distinct from 'successful_sale')
    and amount is distinct from 0
-- результат 0 строк

-- 7. проверка наличия дублей в итоговом запросе
--все CTE из dashboard.sql,
dashboard AS (
    --итоговый запрос из dashboard.sql
)
select
    visit_date,
    utm_source,
    utm_medium,
    utm_campaign,
    count(*) as rows_count
from dashboard
group by 1, 2, 3, 4
having count(*) > 1;
-- результат 0 строк

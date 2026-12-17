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

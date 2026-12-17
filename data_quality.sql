-- проверка наличия >1 лида на каждое посещение
select
    visitor_id,
    count(lead_id)
from leads
group by 1
having count(lead_id) > 1;
-- результат 0 строк

-- проверка наличия дубликатов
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

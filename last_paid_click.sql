--по условию платными каналами считаются:
--cpc, cpm, cpa, youtube, cpp, tg, social.
--единственный неплатный - organic.


-- 1. Последние платные ВИЗИТЫ посетителей (независимо от создания лида)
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
)

select
    lv.visitor_id,
    lv.visit_date,
    lv.source as utm_source,
    lv.medium as utm_medium,
    lv.campaign as utm_campaign,
    l.lead_id,
    l.created_at,
    l.amount,
    l.closing_reason,
    l.status_id
from last_visits as lv
left join leads as l
    on lv.visitor_id = l.visitor_id
order by 8 desc nulls last, 2 asc, 3 asc, 4 asc, 5 asc
--limit 10 (в итоговом CSV топ-10 записей, всего 38 567 строк)
;

-- 2. Последние платные ЛИДЫ

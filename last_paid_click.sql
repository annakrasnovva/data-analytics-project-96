--по условию платными каналами считаются:
--cpc, cpm, cpa, youtube, cpp, tg, social.
--единственный неплатный - organic.


--Последние платные ВИЗИТЫ посетителей (независимо от создания лида)
with last_visits as (
    select distinct on (visitor_id) --поиск по уникальным id
        s.visitor_id,
        s.visit_date,
        s.source as utm_source,
        s.medium as utm_medium,
        s.campaign as utm_campaign
    from sessions s
    where medium != 'organic' --исключение органических переходов, все остальные по условию платные
    order by 1, 2 desc --для правильной работы distinct on
),
    
last_lead_visits as (
    select distinct on (visitor_id)
        s.visitor_id,
        s.visit_date,
        s.source as utm_source,
        s.medium as utm_medium,
        s.campaign as utm_campaign,
        l.lead_id,
        l.created_at,
        l.amount,
        case closing_reason
        	when 'successful_sale' then 'Успешная продажа'
        	when 'not_realized' then 'Не реализовано'
        	when 'in_progress' then 'В работе'
        end as closing_reason,
        l.status_id
    from sessions s
    join leads l
      using (visitor_id)
    where medium != 'organic'
        and s.visit_date <= l.created_at --только посещения до создания лида
    order by 1, 2 desc
)

select
    lv.visitor_id,
    coalesce(llv.visit_date, lv.visit_date) as visit_date,
    coalesce(llv.utm_source, lv.utm_source) as utm_source,
    coalesce(llv.utm_medium, lv.utm_medium) as utm_medium,
    coalesce(llv.utm_campaign, lv.utm_campaign) as utm_campaign,
    llv.lead_id,
    llv.created_at,
    llv.amount,
    llv.closing_reason,
    llv.status_id
from last_visits as lv
left join last_lead_visits as llv
  using (visitor_id)
order by
    amount desc nulls last,
    visit_date asc,
    utm_source asc,
    utm_medium asc,
    utm_campaign asc
--limit 10 в итоговом CSV топ-10 записей
;

with last_visits as (
    select distinct on (visitor_id)
        s.visitor_id,
        s.visit_date,
        s.source as utm_source,
        s.medium as utm_medium,
        s.campaign as utm_campaign
    from sessions s
    where medium != 'organic'
    order by 1, 2 desc
),

visitors as (
    select
        date(visit_date) as visit_date,
        utm_source,
        utm_medium,
        utm_campaign,
        count(visitor_id) as visitors_count
    from last_visits lv
    group by 1, 2, 3, 4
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
        case l.closing_reason
        	when 'successful_sale' then 'Успешная продажа'
        	when 'not_realized' then 'Не реализовано'
        	when 'in_progress' then 'В работе'
        end as closing_reason,
        l.status_id
    from sessions as s
    join leads l
      using (visitor_id)
    where s.medium != 'organic'
        and s.visit_date <= l.created_at
    order by 1, 2 desc
),

leads_cte as (
    select
        utm_source,
        utm_medium,
        utm_campaign,
        date(visit_date) as visit_date,
        count(lead_id) as leads_count,
        count(
            case
                when
                    status_id = 142
                    or closing_reason = 'Успешная продажа'
                    then lead_id
            end
        ) as purchases_count,
        sum(amount) as revenue --у не успешных лидов amount=0 (проверено в data_quality.sql)
    from last_lead_visits
    group by 1, 2, 3, 4
),

ads as (
    select
        date(campaign_date) as campaign_date,
        utm_source,
        utm_medium,
        utm_campaign,
        sum(daily_spent) as total_cost
    from vk_ads
    group by 1, 2, 3, 4
    union all
    select
        date(campaign_date) as campaign_date,
        utm_source,
        utm_medium,
        utm_campaign,
        sum(daily_spent) as total_cost
    from ya_ads
    group by 1, 2, 3, 4
)

select
    coalesce(v.visit_date, lc.visit_date, a.campaign_date) as visit_date, -- дата посещения сайта
    coalesce(v.utm_source, lc.utm_source, a.utm_source) as utm_source, --вк или яндекс
    coalesce(v.utm_medium, lc.utm_medium, a.utm_medium) as utm_medium,
    coalesce(v.utm_campaign, lc.utm_campaign, a.utm_campaign) as utm_campaign,
    v.visitors_count, -- количество посетителей
    lc.leads_count, -- количество лидов из посетивших сайт
    round(
        coalesce(lc.leads_count, 0)::numeric / v.visitors_count::numeric * 100,
        2
    ) as leads_cr_percent, -- конверсия из посетителя в лид
    lc.purchases_count, -- количество успешно закрытых лидов
    a.total_cost, --затраты на рекламу
    lc.revenue, --выручка
    a.total_cost / v.visitors_count as cpu, -- стоимость одного посетителя сайта
    round(
        lc.purchases_count::numeric / nullif(lc.leads_count::numeric, 0) * 100,
        2
    ) as purchases_cr_percents, -- конверсия из лида в сделку
    nullif(a.total_cost, 0) / nullif(lc.leads_count, 0) as cpl, -- стоимость одного лида
    nullif(a.total_cost, 0) / nullif(lc.purchases_count, 0) as cppu, -- стоимость одной успешной сделки
    ((coalesce(lc.revenue, 0) - a.total_cost) / nullif(a.total_cost, 0))
    * 100 as roi_percent -- окупаемость рекламных затрат
from leads_cte as lc
full join visitors as v
    on
        lc.visit_date = v.visit_date
        and lc.utm_source = v.utm_source
        and lc.utm_medium = v.utm_medium
        and lc.utm_campaign = v.utm_campaign
full join ads as a
    on
        coalesce(v.visit_date, lc.visit_date) = a.campaign_date
        and coalesce(v.utm_source, lc.utm_source) = a.utm_source
        and coalesce(v.utm_medium, lc.utm_medium) = a.utm_medium
        and coalesce(v.utm_campaign, lc.utm_campaign) = a.utm_campaign
order by revenue desc nulls last, utm_source;

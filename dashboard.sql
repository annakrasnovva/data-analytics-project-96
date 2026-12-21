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
                    or closing_reason = 'successful_sale'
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
    coalesce (v.visit_date, lc.visit_date, a.campaign_date) as visit_date, --дата посещения сайта
    coalesce (v.utm_source, lc.utm_source, a.utm_source) as utm_source, --вк или яндекс
    coalesce (v.utm_medium, lc.utm_medium, a.utm_medium) as utm_medium,
    coalesce (v.utm_campaign, lc.utm_campaign, a.utm_campaign) as utm_campaign,
    v.visitors_count, --количество посетителей
    lc.leads_count, --кол-во лидов из этих посетителей
    round (coalesce (lc.leads_count, 0):: numeric / v.visitors_count:: numeric * 100, 2) as leads_cr_percent, --конверсия посетителей в лиды
    lc.purchases_count, --количество успено закрытых лидов
    a.total_cost, --затраты на рекламу
    lc.revenue, -- выручка
    coalesce(a.total_cost / v.visitors_count, 0) as cpu, --стоимость привлечения одного посетителя сайта
    case
        when
            lc.leads_count is null or lc.leads_count = 0
            or lc.purchases_count is null or lc.purchases_count = 0 then 0
        else round(lc.purchases_count::numeric / lc.leads_count::numeric * 100, 2)
    end as purchases_cr_percents, --конверсия успешных лидов из всех
    case
        when
            a.total_cost is null or a.total_cost = 0 or lc.leads_count = 0 then 0
        else a.total_cost / lc.leads_count
    end as cpl, --стоимость привлечения одного лида
    case
        when
            a.total_cost is null or a.total_cost = 0
            or lc.purchases_count = 0 then 0
        else a.total_cost / lc.purchases_count
    end as cppu, --стоимость привлечения платящего пользователя
    case
        when a.total_cost is null or a.total_cost = 0 then 0
        else ((lc.revenue - a.total_cost) / a.total_cost) * 100
    end as roi --окупаемость рекламы
from leads_cte lc
full join visitors v
  on
      lc.visit_date = v.visit_date
      and lc.utm_source = v.utm_source
      and lc.utm_medium = v.utm_medium
      and lc.utm_campaign = v.utm_campaign
full join ads as a
  on
      coalesce (v.visit_date, lc.visit_date) = a.campaign_date
      and coalesce (v.utm_source, lc.utm_source) = a.utm_source
      and coalesce (v.utm_medium, lc.utm_medium) = a.utm_medium
      and coalesce (v.utm_campaign, lc.utm_campaign) = a.utm_campaign
;

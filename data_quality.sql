-- проверка наличия >1 лида на каждое посещение
select
    visitor_id,
    count(lead_id)
from leads
group by 1
having count(lead_id) > 1;
-- результат 0 строк

-- Read-only checks of the Nao answers (Q1..Q10), same definitions as the SQL shown in the screenshots.
.headers on
.print '== Q1: Solidarite share by department (agg_zone_profile x dim_zone)'
with t as (
  select z.department, sum(a.validation_count) as tot,
         sum(a.validation_count) filter (where a.profile = 'Solidarité') as sol
  from agg_zone_profile a join dim_zone z using (zone_id) group by 1)
select department, sol, tot, round(100.0 * sol / tot, 2) as pct from t order by pct desc;

.print '== Q2: top 5 outside Paris, total >= 1M (station_label, department)'
select z.station_label, z.department, sum(f.validation_count) as tot,
       sum(f.validation_count) filter (where f.profile = 'Jeunes') as jeunes,
       round(100.0 * sum(f.validation_count) filter (where f.profile = 'Jeunes') / sum(f.validation_count), 2) as pct
from fct_validation_daily f join dim_zone z using (zone_id)
where z.department != '75' group by 1, 2 having sum(f.validation_count) >= 1000000
order by pct desc limit 5;

.print '== Q3: Jeunes by weekday and top months'
select d.weekday_number, d.weekday_name, sum(f.validation_count) as total, count(distinct f.day) as n_days,
       round(sum(f.validation_count) * 1.0 / count(distinct f.day)) as avg_per_day
from fct_validation_daily f join dim_day d using (day) where f.profile = 'Jeunes'
group by 1, 2 order by avg_per_day desc;
select strftime(date_trunc('month', day), '%Y-%m') as month, sum(validation_count) as total
from fct_validation_daily where profile = 'Jeunes' group by 1 order by total desc limit 4;
select strftime(date_trunc('month', day), '%Y-%m') as month, sum(validation_count) as total
from fct_validation_daily where profile = 'Jeunes' and day between '2025-08-01' and '2025-08-31' group by 1;

.print '== Q4: Toussaint, Jeunes vs Actifs, average per working day'
with j as (select f.day, f.profile, sum(f.validation_count) as v from fct_validation_daily f
           where f.profile in ('Jeunes', 'Actifs') group by 1, 2),
x as (select j.*, d.day_category, d.school_vacation_name from j join dim_day d using (day))
select profile,
  round(avg(v) filter (where day between '2025-10-01' and '2025-10-17' and day_category = 'JOHV')) as oct_johv,
  count(distinct day) filter (where day between '2025-10-01' and '2025-10-17' and day_category = 'JOHV') as n_oct,
  round(avg(v) filter (where school_vacation_name ilike '%toussaint%' and day_category = 'JOVS')) as toussaint_jovs,
  count(distinct day) filter (where school_vacation_name ilike '%toussaint%' and day_category = 'JOVS') as n_tous,
  round(avg(v) filter (where day_category = 'JOHV')) as johv_year,
  count(distinct day) filter (where day_category = 'JOHV') as n_johv
from x group by 1;

.print '== Q5: the 5 stations proposed, Solidarite share, simple mean vs weighted'
with s as (select z.station_label, z.department, sum(f.validation_count) as tot,
           sum(f.validation_count) filter (where f.profile = 'Solidarité') as sol
           from fct_validation_daily f join dim_zone z using (zone_id)
           where z.station_label in ('Gare du Nord (Paris 10e)', 'Saint-Denis (Saint-Denis)',
                 'Garges - Sarcelles (Garges-lès-Gonesse)', 'La Courneuve - 8 Mai 1945 (La Courneuve)', 'Juvisy (Juvisy-sur-Orge)')
           group by 1, 2)
select station_label, sol, tot, round(100.0 * sol / tot, 2) as pct from s order by pct;
with s as (select z.station_label, sum(f.validation_count) as tot,
           sum(f.validation_count) filter (where f.profile = 'Solidarité') as sol
           from fct_validation_daily f join dim_zone z using (zone_id)
           where z.station_label in ('Gare du Nord (Paris 10e)', 'Saint-Denis (Saint-Denis)',
                 'Garges - Sarcelles (Garges-lès-Gonesse)', 'La Courneuve - 8 Mai 1945 (La Courneuve)', 'Juvisy (Juvisy-sur-Orge)')
           group by 1)
select count(*) as n_stations, sum(sol) as sol_total, round(avg(100.0 * sol / tot), 2) as simple_mean_pct,
       round(100.0 * sum(sol) / sum(tot), 2) as weighted_pct from s;

.print '== Q6: coverage of Jeunes validations (by zone_id and by station_label)'
with s as (select z.zone_id, sum(f.validation_count) as v from fct_validation_daily f join dim_zone z using (zone_id)
           where f.profile = 'Jeunes' group by 1),
r as (select v, row_number() over (order by v desc) as n, sum(v) over (order by v desc rows unbounded preceding) as c, sum(v) over () as t from s)
select count(*) as n_zones, max(t) as total,
       min(n) filter (where c >= 0.5 * t) as n_for_50pct,
       round(100.0 * max(c) filter (where n = 3) / max(t), 2) as top3, round(100.0 * max(c) filter (where n = 10) / max(t), 2) as top10,
       round(100.0 * max(c) filter (where n = 25) / max(t), 2) as top25 from r;
with s as (select z.station_label, sum(f.validation_count) as v from fct_validation_daily f join dim_zone z using (zone_id)
           where f.profile = 'Jeunes' group by 1),
r as (select v, row_number() over (order by v desc) as n, sum(v) over (order by v desc rows unbounded preceding) as c, sum(v) over () as t from s)
select count(*) as n_labels, min(n) filter (where c >= 0.5 * t) as n_for_50pct from r;

.print '== Q7: days deviating more than 20% from the mean of their weekday'
with d as (select f.day, sum(f.validation_count) as v from fct_validation_daily f group by 1),
x as (select d.day, d.v, dd.weekday_name, avg(d.v) over (partition by dd.weekday_number) as m,
      d.v / avg(d.v) over (partition by dd.weekday_number) - 1 as dev from d join dim_day dd using (day))
select count(*) filter (where abs(dev) > 0.2) as n_all,
       count(*) filter (where abs(dev) > 0.2 and day between '2025-07-29' and '2025-08-29') as n_summer,
       count(*) filter (where abs(dev) > 0.2 and dev > 0) as n_up from x;
with d as (select f.day, sum(f.validation_count) as v from fct_validation_daily f group by 1),
x as (select d.day, d.v, dd.weekday_name, avg(d.v) over (partition by dd.weekday_number) as m,
      d.v / avg(d.v) over (partition by dd.weekday_number) - 1 as dev from d join dim_day dd using (day))
select day, weekday_name, v, round(100 * dev, 1) as dev_pct from x
where day in ('2026-01-01', '2026-05-15', '2025-11-10', '2026-05-14', '2026-06-21', '2026-04-12', '2025-12-25') order by day;

.print '== Q8: closest and farthest profile mix vs La Defense (euclidean on 5 shares, all stations)'
with p as (select z.station_label as s, a.profile, sum(a.validation_count) as v
           from agg_zone_profile a join dim_zone z using (zone_id) group by 1, 2),
sh as (select s, profile, 100.0 * v / sum(v) over (partition by s) as pct, sum(v) over (partition by s) as tot from p),
w as (select s, max(tot) as tot,
      max(pct) filter (where profile = 'Actifs') as a, max(pct) filter (where profile = 'Occasionnels') as o,
      max(pct) filter (where profile = 'Jeunes') as j, max(pct) filter (where profile = 'Solidarité') as so,
      max(pct) filter (where profile = 'Autres') as au from sh group by 1),
ref as (select * from w where s = 'La Défense (Puteaux)')
select w.s, w.tot, round(sqrt(power(w.a - ref.a, 2) + power(w.o - ref.o, 2) + power(w.j - ref.j, 2) + power(w.so - ref.so, 2) + power(w.au - ref.au, 2)), 2) as dist,
       round(w.a, 2) as actifs, round(w.o, 2) as occ
from w, ref where w.s <> ref.s order by dist asc limit 3;
with p as (select z.station_label as s, a.profile, sum(a.validation_count) as v
           from agg_zone_profile a join dim_zone z using (zone_id) group by 1, 2),
sh as (select s, profile, 100.0 * v / sum(v) over (partition by s) as pct, sum(v) over (partition by s) as tot from p),
w as (select s, max(tot) as tot,
      max(pct) filter (where profile = 'Actifs') as a, max(pct) filter (where profile = 'Occasionnels') as o,
      max(pct) filter (where profile = 'Jeunes') as j, max(pct) filter (where profile = 'Solidarité') as so,
      max(pct) filter (where profile = 'Autres') as au from sh group by 1),
ref as (select * from w where s = 'La Défense (Puteaux)')
select w.s, w.tot, round(sqrt(power(w.a - ref.a, 2) + power(w.o - ref.o, 2) + power(w.j - ref.j, 2) + power(w.so - ref.so, 2) + power(w.au - ref.au, 2)), 2) as dist,
       round(w.a, 2) as actifs, round(w.o, 2) as occ
from w, ref where w.s <> ref.s order by dist desc limit 3;

.print '== Q10: Jeunes share, ticket types, vacation effect, weekend effect'
select round(100.0 * sum(validation_count) filter (where profile = 'Jeunes') / sum(validation_count), 2) as jeunes_share,
       sum(validation_count) filter (where profile = 'Jeunes') as jeunes_total, sum(validation_count) as total
from fct_validation_daily;
select ticket_type, sum(validation_count) as v from fct_validation_daily where profile = 'Jeunes' group by 1;
with j as (select f.day, sum(f.validation_count) as v from fct_validation_daily f where f.profile = 'Jeunes' group by 1),
x as (select j.v, d.day_category, d.weekday_number from j join dim_day d using (day))
select round(avg(v) filter (where day_category = 'JOHV')) as johv, round(avg(v) filter (where day_category = 'JOVS')) as jovs,
       round(100 * (avg(v) filter (where day_category = 'JOVS') / avg(v) filter (where day_category = 'JOHV') - 1), 1) as vac_effect_pct,
       round(avg(v) filter (where weekday_number between 1 and 5)) as weekday_avg, round(avg(v) filter (where weekday_number in (6, 7))) as weekend_avg,
       round(100 * (avg(v) filter (where weekday_number in (6, 7)) / avg(v) filter (where weekday_number between 1 and 5) - 1), 1) as weekend_effect_pct
from x;

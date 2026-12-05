-- Dimension of the days of the study: 1 row = 1 day, from the first to the
-- last day of the validation files (365 days, 2025-07-01 to 2026-06-30), so a
-- new quarter extends it by itself.
--
-- Choices:
--   - school vacations are the "Vacances ..." periods of the pupils
--     (population "-" or "Élèves"), from the start date included to the end
--     date excluded. The teachers' summer period ends one to three days earlier and
--     is left out (hypothesis: pupils, not staff, drive the network);
--   - a bridge day is a weekday of a "Pont ..." period that is not a public
--     holiday (Friday 2026-05-15, the Ascension bridge). Other bridges, such as
--     Monday 2025-11-10, are not in the calendars and stay ordinary days;
--   - the day category follows the IDFM documentation (JOHV, SAHV, JOVS, SAVS,
--     DIJFP). The tests run in order and the first true one wins: Sunday,
--     public holiday or bridge first, then Saturday, then weekday; vacations
--     only split Saturdays and weekdays;
--   - a week is complete when its seven days are in the study period, so a
--     weekly curve can flag the two partial weeks.

with validation_days as (

    select
        min(day) as first_day,
        max(day) as last_day

    from {{ ref('stg_validations__daily') }}

),

days as (

    select cast(unnest(generate_series(first_day, last_day, interval 1 day)) as date) as day
    from validation_days

),

school_periods as (

    select distinct
        period_name,
        start_date,
        end_date

    from {{ ref('stg_school_calendar__periods') }}
    where population in ('-', 'Élèves')

),

school_vacation_days as (

    select
        days.day,
        min(school_periods.period_name) as school_vacation_name

    from days
    inner join school_periods
        on days.day >= school_periods.start_date
        and days.day < school_periods.end_date
    where school_periods.period_name like 'Vacances%'
    group by days.day

),

bridge_days as (

    select distinct days.day

    from days
    inner join school_periods
        on days.day >= school_periods.start_date
        and days.day < school_periods.end_date
    where school_periods.period_name like 'Pont%'
        and isodow(days.day) <= 5

),

public_holidays as (

    select holiday_date, holiday_name
    from {{ ref('stg_public_holidays__days') }}

),

flagged as (

    select
        days.day,
        cast(date_trunc('week', days.day) as date) as week_start,
        isodow(days.day) as weekday_number,
        school_vacation_days.school_vacation_name,
        public_holidays.holiday_name as public_holiday_name,
        (bridge_days.day is not null and public_holidays.holiday_date is null) as is_bridge_day

    from days
    left join school_vacation_days
        on days.day = school_vacation_days.day
    left join bridge_days
        on days.day = bridge_days.day
    left join public_holidays
        on days.day = public_holidays.holiday_date

)

select
    day,
    week_start,
    weekday_number,
    case weekday_number
        when 1 then 'Lundi'
        when 2 then 'Mardi'
        when 3 then 'Mercredi'
        when 4 then 'Jeudi'
        when 5 then 'Vendredi'
        when 6 then 'Samedi'
        when 7 then 'Dimanche'
    end as weekday_name,
    school_vacation_name,
    school_vacation_name is not null as is_school_vacation,
    public_holiday_name,
    is_bridge_day,
    case
        when weekday_number = 7 or public_holiday_name is not null or is_bridge_day then 'DIJFP'
        when weekday_number = 6 and school_vacation_name is not null then 'SAVS'
        when weekday_number = 6 then 'SAHV'
        when school_vacation_name is not null then 'JOVS'
        else 'JOHV'
    end as day_category,
    count(*) over (partition by week_start) = 7 as is_complete_week

from flagged

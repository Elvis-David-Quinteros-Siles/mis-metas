-- RF-10.3: consultas de cada persona por día, en su zona horaria.
create table ai_usage (
    user_id       uuid    not null references users (id) on delete cascade,
    usage_date    date    not null,
    request_count integer not null check (request_count >= 0),
    primary key (user_id, usage_date)
);

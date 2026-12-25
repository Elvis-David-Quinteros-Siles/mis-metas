-- Solo el id, para que los demás teléfonos también eliminen la meta. Nunca textos.
create table purged_goals (
    goal_id  uuid    not null,
    user_id  uuid    not null references users (id) on delete cascade,
    revision integer not null,
    primary key (user_id, goal_id)
);

create index purged_goals_cambios on purged_goals (user_id, revision);
create index refresh_sessions_vencidas on refresh_sessions (expires_at);

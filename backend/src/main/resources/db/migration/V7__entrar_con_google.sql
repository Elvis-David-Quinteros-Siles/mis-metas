-- RF-01.8: una cuenta puede entrar con contraseña, con Google o de las dos formas.
alter table users alter column password_hash drop not null;
alter table users add column google_subject text unique;
alter table users add constraint users_con_forma_de_entrar
    check (password_hash is not null or google_subject is not null);

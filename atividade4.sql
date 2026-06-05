use sakila;
create table if not exists logs_auditoria (
    id_log int auto_increment primary key,
    tabela varchar(50),
    campo varchar(50),
    valor_antigo varchar(255),
    valor_novo varchar(255),
    data_log timestamp default current_timestamp
);

drop trigger if exists trg_customer_update;
delimiter //
create trigger trg_customer_update
before update on customer
for each row
begin
    if old.active <> new.active then
        insert into logs_auditoria(tabela, campo, valor_antigo, valor_novo)
        values('customer','active',old.active,new.active);
    end if;
end;
//
delimiter ;

drop trigger if exists trg_payment_insert;
delimiter //
create trigger trg_payment_insert
after insert on payment
for each row
begin
    insert into logs_auditoria(tabela, campo, valor_antigo, valor_novo)
    values('payment','amount',null,new.amount);
end;
//
delimiter ;

drop trigger if exists trg_rental_insert;
delimiter //
create trigger trg_rental_insert
after insert on rental
for each row
begin
    insert into logs_auditoria(tabela, campo, valor_antigo, valor_novo)
    values('rental','rental_id',null,new.rental_id);
end;
//
delimiter ;

drop procedure if exists prc_alugar_clientes_inativos;
delimiter //
create procedure prc_alugar_clientes_inativos()
begin
    declare v_finished int default 0;
    declare v_customer_id int;
    declare v_staff_id int default 1;
    declare v_inventory_id int;
    declare v_amount decimal(5,2);
    declare v_duration int;

    declare cur_clientes cursor for
        select c.customer_id
        from customer c
        join payment p on c.customer_id = p.customer_id
        group by c.customer_id
        having sum(p.amount) > 50
           and max(c.active)=0
        limit 5;

    declare continue handler for not found set v_finished=1;

    start transaction;

    create temporary table top_filmes
    select f.film_id, f.rental_rate, f.rental_duration, count(*) qtd
    from rental r
    join inventory i on r.inventory_id=i.inventory_id
    join film f on i.film_id=f.film_id
    group by f.film_id
    order by qtd desc
    limit 5;

    select min(rental_duration) into v_duration from top_filmes;

    open cur_clientes;
    cliente_loop: loop
        fetch cur_clientes into v_customer_id;
        if v_finished=1 then
            leave cliente_loop;
        end if;

        update customer set active=1 where customer_id=v_customer_id;

        begin
            declare done int default 0;
            declare v_film_id int;
            declare v_rate decimal(5,2);
            declare cur_filmes cursor for select film_id, rental_rate from top_filmes;
            declare continue handler for not found set done=1;

            open cur_filmes;
            filme_loop: loop
                fetch cur_filmes into v_film_id, v_rate;
                if done=1 then
                    leave filme_loop;
                end if;

                select inventory_id into v_inventory_id
                from inventory
                where film_id=v_film_id
                limit 1;

                insert into rental(rental_date, inventory_id, customer_id, staff_id)
                values(now(), v_inventory_id, v_customer_id, v_staff_id);

                set v_amount = v_rate;

                insert into payment(customer_id, staff_id, rental_id, amount, payment_date)
                values(v_customer_id, v_staff_id, last_insert_id(), v_amount, date_add(now(), interval v_duration day));
            end loop;
            close cur_filmes;
        end;
    end loop;
    close cur_clientes;

    commit;
end;
//
delimiter ;

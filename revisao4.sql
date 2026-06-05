-- questão a
drop view if exists vw_clientes_saldo;
create view vw_clientes_saldo as
select 
    c.customernumber,
    c.creditlimit,
    ifnull(sum(p.amount), 0) as totalpago,
    c.creditlimit - ifnull(sum(p.amount), 0) as saldo
from customers c
left join payments p on c.customernumber = p.customernumber
group by c.customernumber, c.creditlimit;

-- questão b
drop table if exists tbl_clientes_saldo;
create table tbl_clientes_saldo as
select * from vw_clientes_saldo;

-- questão c
drop table if exists tbl_auditoria;
create table tbl_auditoria (
    id int auto_increment primary key,
    descricao varchar(255),
    datamodificacao datetime default current_timestamp
);

-- questão d
alter table tbl_clientes_saldo
add column juro decimal(10,2),
add column montante decimal(10,2);

-- questão e
drop trigger if exists trg_auditoria_clientes;
delimiter //
create trigger trg_auditoria_clientes
after update on tbl_clientes_saldo
for each row
begin
    insert into tbl_auditoria (descricao)
    values (concat('registro atualizado do cliente ', new.customernumber));
end //
delimiter ;

-- questão f
drop function if exists fn_juros_simples;
delimiter //
create function fn_juros_simples(capital decimal(10,2), taxa decimal(5,4), periodo int)
returns decimal(10,2)
deterministic
begin
    declare juros decimal(10,2);
    set juros = capital * taxa * periodo;
    return juros;
end //
delimiter ;

-- questão g
drop procedure if exists sp_atualiza_juros;
delimiter //
create procedure sp_atualiza_juros(in p_taxa decimal(5,4), in p_periodo int)
begin
    declare v_cliente int;
    declare v_saldo decimal(10,2);
    declare v_juros decimal(10,2);
    declare v_montante decimal(10,2);
    declare fim int default 0;
    
    declare cur cursor for 
        select customernumber, saldo from tbl_clientes_saldo;
    declare continue handler for not found set fim = 1;

    start transaction;
    
    open cur;
    loop_cursor: loop
        fetch cur into v_cliente, v_saldo;
        if fim = 1 then 
            leave loop_cursor;
        end if;
        
        if v_saldo < 0 then
            set v_juros = fn_juros_simples(abs(v_saldo), p_taxa, p_periodo);
            set v_montante = v_juros + abs(v_saldo);
            
            update tbl_clientes_saldo
            set juro = v_juros,
                montante = v_montante
            where customernumber = v_cliente;
        end if;
    end loop loop_cursor;
    
    close cur;
    commit;
end //
delimiter ;

-- questão h
call sp_atualiza_juros(0.05, 3);

select * from tbl_clientes_saldo;
select * from tbl_auditoria;

use classicmodels;

-- Questao A
create or replace view view_produto(valor_total, Codigo_Produto)
as
with cte_produto
as
(
select * from products group by productCode
),
 cte_offices
as(
select * from offices where city in("London", "Tokyo") 
)
, cte_orders
as(
select * from orders where Year(orderDate) = 2003 and Month(orderDate) in(4,5,6)
)
, cte_customers
as(
select * from customers where creditLimit > 100000
)
select sum(quantityOrdered*buyprice), productCode from cte_produto join orderdetails using(productCode) join cte_orders using(orderNumber) join cte_customers using(customerNumber) 
join employees on(salesRepEmployeeNumber = employeeNumber) join cte_offices using(officeCode) group by productCode limit 5 ;
select * from view_produto;

-- Questao B

use sakila;
 delimiter %
 create procedure pr_filme(in store int)
 begin
 
 end %
 delimiter ;



create table CREDITO_CLIENTE(
cliente varchar(50) primary key not null,
total float not null,
limite_de_credito  float not null,
 analise varchar(50) not null
);
create or replace view view_total_pago(Nome_Cliente, Numero_Cliente,total_pago, limite_credito) as
select customerName,customerNumber,sum(amount), creditLimit 
from payments 
join customers using(customerNumber)
where Year(paymentDate) in (2003, 2005) and creditLimit > 100000
group by customerNumber
order by customerNumber;

delimiter %
create procedure pc_cliente()
begin
declare total_registros int default 0;
declare var_contador int default 0;
declare var_Nome varchar(50);
declare var_total float ;
declare var_limite_credito float ;
declare var_analise varchar(50);
declare var_diferenca float;
select ifnull(count(*),0) into total_registros from  view_total_pago;
repeat
select Nome_Cliente, total_pago, limite_credito
into var_Nome, var_total, var_limite_credito
from view_total_pago
LIMIT 1 OFFSET var_contador;

set var_diferenca = var_limite_credito - var_total;

set var_analise = case
when var_diferenca < 0 then " Entrar em contato com o cliente"
else "Sugerir aumento de crédito"
end;

insert into CREDITO_CLIENTE(cliente, total, limite_de_credito, analise)
values (var_Nome, var_total, var_limite_credito, var_analise);

set var_contador = var_contador +1;
until var_contador >= total_registros
end repeat;

end%
delimiter ;
call pc_cliente();
select * from CREDITO_CLIENTE group by cliente;


-- Questao B
use sakila;

delimiter %
create procedure pr_loja(in store int)
begin
select concat("O nome do filme: ", film.title, " da categoria " , category.name) as Texto, store
from  customer
join rental on(customer.customer_id = rental.customer_id)
join inventory using(inventory_id)
join film on(inventory.film_id = film.film_id)
join film_category on(film_category.film_id = film.film_id)
join category using(category_id)
where customer.store_id = store
group by store
order by film.title desc
limit 1;
end %
delimiter ;
drop procedure pr_loja;
call pr_loja(2);


-- Questao C
use classicmodels;
delimiter %
create procedure pr_cliente(in codigo_cliente int, in codigo_vendedor int, in limite_credito decimal)
begin
declare total_registros int default 0;
declare var_contador int default 0;
declare var_cliente varchar(50);
declare var_employee float ;
declare var_limite_credito float ;
declare var_analise varchar(50);
declare numero_pedido int;
declare estoque int;
select ifnull(customerNumber, 1), salesRepEmployeeNumber
into  var_cliente, var_employee
from customers join employees on(employeeNumber = salesRepEmployeeNumber);

if var_employee = null then
select ifnull(customerNumber, 1), employeeNumber, creditLimit, orderNumber + 1
into  var_cliente, var_employee, var_limite_credito, numero_pedido
from customers join employees on(employeeNumber = salesRepEmployeeNumber)
join orders using(customerNumber);

insert into orders(orderNumber, orderDate, requiredDate, shippedDate, status, customernumber)
values ("Maior Numero mais 1", current_date(), date_format(current_date() + 7, '%Y-%m-%d'), date_format(current_date() + 5, '%Y-%m-%d'), 'Shipped', codigo_cliente);

select max(quantityInStock) into estoque from products;
else
select "Processo não foi concluido com sucesso";
drop procedure pr_cliente;
end if;
end %
delimiter ;

-- Questao D
use world;
create table Questao_D(
select country.Name as Nome_Pais, Population/SurfaceArea as Densidade, Region, Language,case
when Population/SurfaceArea > 100 then "Pais Populoso"
else "Dentro do padrão"
end as analise
from country join countrylanguage on(CountryCode = Code)
where Region = "Southern Europe" and Language = "Serbo-Croatian"
);

select * from Questao_D;

-- Questao E

delimiter %
create procedure pr_rotina(in programar varchar(50))
begin
declare var_rotina varchar(50);
select 'Chegar  da escola' as primeiro_passo,
          'Almoçar' as segundo_passo,
          concat('Abro o computador e programo:',programar) as terceiro_passo,
          'Janto com minha família ' as quarto_passo,
          'Vejo jogo do mengão' as quinto_passo;

end %
delimiter ;

call pr_rotina("SQL");
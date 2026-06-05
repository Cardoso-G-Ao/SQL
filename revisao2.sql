/* ============================================================
   QUESTÃO A
   View com CTEs (ClassicModels)
   ============================================================ */
create or replace view view_produto (valor_total, Codigo_Produto) as
with
cte_offices as (
    select officeCode
    from offices
    where city in ('London', 'Tokyo')
),
cte_employees as (
    select employeeNumber
    from employees
    where officeCode in (select officeCode from cte_offices)
),
cte_customers as (
    select customerNumber
    from customers
    where salesRepEmployeeNumber in (select employeeNumber from cte_employees)
      and creditLimit > 100000
),
cte_orders as (
    select orderNumber
    from orders
    where year(orderDate) = 2003
      and quarter(orderDate) = 2
      and customerNumber in (select customerNumber from cte_customers)
),
cte_orderdetails as (
    select od.productCode,
           sum(od.quantityOrdered * od.priceEach) as valor_total
    from orderdetails od
    where od.orderNumber in (select orderNumber from cte_orders)
    group by od.productCode
)
select valor_total, productCode
from cte_orderdetails
order by valor_total desc
limit 5;



/* ============================================================
   QUESTÃO B
   Procedure (Sakila) – Filme mais alugado
   ============================================================ */
delimiter //
create procedure filme_mais_alugado (in p_store_id int)
begin
    declare v_filme varchar(100);
    declare v_categoria varchar(50);

    select f.title, c.name
    into v_filme, v_categoria
    from rental r
    inner join inventory i on r.inventory_id = i.inventory_id
    inner join film f on i.film_id = f.film_id
    inner join film_category fc on f.film_id = fc.film_id
    inner join category c on fc.category_id = c.category_id
    where i.store_id = p_store_id
    group by f.film_id, f.title, c.name
    order by count(*) desc
    limit 1;

    select concat('O filme mais alugado é: "', v_filme,
                  '" que do gênero: "', v_categoria, '"') as Resultado;
end //
delimiter ;



/* ============================================================
   QUESTÃO C
   Procedure (ClassicModels) – Criar pedido de cliente
   ============================================================ */
delimiter //
create procedure cria_pedido_cliente (
    in p_customerNumber int,
    in p_salesRep int,
    in p_creditLimit decimal(10,2),
    in p_matricula int
)
begin
    declare v_exists int;
    declare v_vendedor int;
    declare v_orderNumber int;
    declare v_productCode varchar(15);
    declare v_msrp decimal(10,2);

    -- Verifica se cliente existe
    select count(*) into v_exists
    from customers
    where customerNumber = p_customerNumber;

    if v_exists = 0 then
        select 'Cliente não existe' as Resultado;
        leave proc_end;
    end if;

    -- Verifica se já tem vendedor
    select salesRepEmployeeNumber into v_vendedor
    from customers
    where customerNumber = p_customerNumber;

    if v_vendedor is not null then
        select 'Processo não foi concluído com sucesso' as Resultado;
        leave proc_end;
    end if;

    -- Atualiza vendedor e limite
    update customers
    set salesRepEmployeeNumber = p_salesRep,
        creditLimit = p_creditLimit
    where customerNumber = p_customerNumber;

    -- Pega maior orderNumber
    select max(orderNumber) + 1 into v_orderNumber
    from orders;

    -- Cria novo pedido
    insert into orders (orderNumber, orderDate, requiredDate, shippedDate, status, customerNumber)
    values (v_orderNumber, current_date(),
            date_add(current_date(), interval 7 day),
            date_add(current_date(), interval 5 day),
            'Shipped', p_customerNumber);

    -- Produto com maior estoque
    select productCode, MSRP
    into v_productCode, v_msrp
    from products
    order by quantityInStock desc
    limit 1;

    -- Inserir item pedido
    insert into orderdetails (orderNumber, productCode, quantityOrdered, priceEach, orderLineNumber)
    values (v_orderNumber, v_productCode, right(p_matricula,3), v_msrp*0.2, 1);

    -- Atualizar estoque
    update products
    set quantityInStock = quantityInStock - right(p_matricula,3)
    where productCode = v_productCode;

    select 'Pedido criado com sucesso!' as Resultado;

    proc_end: begin end;
end //
delimiter ;



/* ============================================================
   QUESTÃO D
   Criar tabela de análise (World Database)
   ============================================================ */
create table analise_paises as
select country.Name as Pais,
       (country.Population / country.SurfaceArea) as Densidade,
       case
           when (country.Population / country.SurfaceArea) > 100
                then 'Pais Populoso'
           else 'Dentro do Padrão'
       end as Analise
from country
inner join countrylanguage cl on cl.CountryCode = country.Code
where country.Region = 'Southern Europe'
  and cl.Language = 'Serbo-Croatian';



/* ============================================================
   QUESTÃO E
   Procedure com rotina (Exemplo pessoal)
   ============================================================ */
delimiter //
create procedure rotina_estudo (in p_nome varchar(50))
begin
    select concat(p_nome, ': Passo 1 - Acordar cedo') as Etapa;
    select concat(p_nome, ': Passo 2 - Revisar conteúdo') as Etapa;
    select concat(p_nome, ': Passo 3 - Praticar exercícios') as Etapa;
    select concat(p_nome, ': Passo 4 - Fazer resumo') as Etapa;
    select concat(p_nome, ': Passo 5 - Revisar antes de dormir') as Etapa;
end //
delimiter ;

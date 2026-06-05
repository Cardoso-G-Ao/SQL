DELIMITER $$

DROP PROCEDURE IF EXISTS sp_pedido_top5_por_cliente_vendedor $$
CREATE PROCEDURE sp_pedido_top5_por_cliente_vendedor (
    IN p_cliente_id INT,
    IN p_vendedor_id INT
)
BEGIN
    DECLARE done INT DEFAULT 0;
    DECLARE v_produto_id INT;
    DECLARE v_unit_price DECIMAL(15,2);
    DECLARE v_stock INT;
    DECLARE v_qty INT DEFAULT 1;
    DECLARE v_pedido_id BIGINT;
    DECLARE v_total DECIMAL(15,2) DEFAULT 0.00;
    DECLARE v_order_date DATETIME;

    DECLARE cur_top5 CURSOR FOR
        SELECT pi.produto_id
        FROM pedido_itens pi
        GROUP BY pi.produto_id
        ORDER BY SUM(pi.quantity) DESC
        LIMIT 5;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Erro na procedure: transação revertida';
    END;

    START TRANSACTION;

    SET v_order_date = NOW();
    INSERT INTO pedidos (cliente_id, vendedor_id, order_date, total_amount)
    VALUES (p_cliente_id, p_vendedor_id, v_order_date, 0.00);
    SET v_pedido_id = LAST_INSERT_ID();

    OPEN cur_top5;

    the_loop: LOOP
        FETCH cur_top5 INTO v_produto_id;
        IF done = 1 THEN
            LEAVE the_loop;
        END IF;

        SELECT price, stock INTO v_unit_price, v_stock
        FROM produtos
        WHERE id = v_produto_id
        FOR UPDATE;

        IF v_stock IS NULL OR v_stock < v_qty THEN
            ITERATE the_loop;
        END IF;

        INSERT INTO pedido_itens (pedido_id, produto_id, quantity, unit_price)
        VALUES (v_pedido_id, v_produto_id, v_qty, v_unit_price);

        UPDATE produtos
        SET stock = stock - v_qty
        WHERE id = v_produto_id;

        SET v_total = v_total + (v_unit_price * v_qty);

    END LOOP the_loop;

    CLOSE cur_top5;

    UPDATE pedidos
    SET total_amount = v_total
    WHERE id = v_pedido_id;

    INSERT INTO pagamentos (pedido_id, amount, due_date, paid)
    VALUES (v_pedido_id, v_total, DATE_ADD(v_order_date, INTERVAL 10 DAY), 0);

    INSERT IGNORE INTO cliente_vendedor (cliente_id, vendedor_id)
    VALUES (p_cliente_id, p_vendedor_id);

    UPDATE clientes
    SET credit_limit = 100000.00
    WHERE id = p_cliente_id;

    COMMIT;

END $$
DELIMITER ;

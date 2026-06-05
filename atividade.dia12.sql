use classicmodels;
CREATE PROCEDURE CriarPedidoClienteSemCredito(IN param_customerNumber INT, IN param_salesRepEmployeeNumber INT
)
BEGIN
    DECLARE done BOOL DEFAULT FALSE;
    declare var_productCode VARCHAR(15);
    DECLARE var_quantity INT DEFAULT 411;
    DECLARE var_orderNumber INT;
    DECLARE var_stockQuantity INT;
    DECLARE var_error INT DEFAULT 0;
    DECLARE var_numPedido INT;

    -- Cursor para os 5 produtos mais vendidos
    DECLARE cursor_products CURSOR FOR
        SELECT productCode
        FROM orderdetails
        GROUP BY productCode
        ORDER BY SUM(quantityOrdered) DESC
        LIMIT 5;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;

    START TRANSACTION;

    -- 1 - Atualiza crédito do cliente para 100.000
    UPDATE customers
    SET creditLimit = 100000
    WHERE customerNumber = param_customerNumber;

    -- 2 - Insere pedido
    INSERT INTO orders (orderNumber, orderDate, requiredDate, status, customerNumber, salesRepEmployeeNumber)
    VALUES (MAX(orderNumber) + 1, CURDATE(), DATE_ADD(CURDATE(), INTERVAL 7 DAY), 'In Process', param_customerNumber, param_salesRepEmployeeNumber);

    -- 3 - Gerar itens do pedido para os 5 produtos mais vendidos
    OPEN cursor_products;

    read_loop: LOOP
        FETCH cursor_products INTO var_productCode;
        IF done THEN
            LEAVE read_loop;
        END IF;

        -- Verifica estoque disponível
        SELECT quantityInStock INTO var_stockQuantity
        FROM products
        WHERE productCode = var_productCode;

        IF var_stockQuantity < var_quantity THEN
            SET var_error = 1;
            LEAVE read_loop;
        END IF;

        -- Insere item do pedido
        INSERT INTO orderdetails (orderNumber, productCode, quantityOrdered, priceEach, orderLineNumber)
        VALUES (
            MAX(orderNumber) + 1,
            var_productCode,
            var_quantity,
            (SELECT buyPrice FROM products WHERE productCode = var_productCode),
            (SELECT COALESCE(MAX(orderLineNumber), 0) + 1 FROM orderdetails WHERE orderNumber = var_orderNumber)
        );

        -- Dá baixa no estoque
        UPDATE products
        SET quantityInStock = quantityInStock - var_quantity
        WHERE productCode = var_productCode;

    END LOOP;

    CLOSE cur_products;

    IF var_error = 1 THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Estoque insuficiente para algum produto. Transação abortada.';
    ELSE
        -- 6 - Vincula cliente com vendedor (já está vinculado no pedido, mas vou atualizar o campo na tabela customers)
        UPDATE customers
        SET salesRepEmployeeNumber = param_salesRepEmployeeNumber
        WHERE customerNumber = param_customerNumber;

        -- 7 - Insere pagamento (faturamento do pedido)
        INSERT INTO payments (customerNumber, checkNumber, paymentDate, amount)
        VALUES (
            param_customerNumber,
            CONCAT('CHK', var_orderNumber), -- Exemplo de checkNumber
            CURDATE(),
            (SELECT SUM(quantityOrdered * priceEach) FROM orderdetails WHERE orderNumber = MAX(orderNumber) + 1)
        );

        COMMIT;
    END IF;

END $$

DELIMITER ;
CREATE DATABASE LojaBancoDados2;
USE LojaBancoDados2; 

CREATE TABLE Produto (
    CodigoProduto INT PRIMARY KEY AUTO_INCREMENT,
    nome VARCHAR(100) NOT NULL,
    descricao TEXT,
    qtde_estoque INT NOT NULL DEFAULT 0 CHECK (qtde_estoque >= 0)
);
CREATE TABLE Cliente (
    CodigoCliente INT PRIMARY KEY AUTO_INCREMENT,
    nome VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE,
    cpf CHAR(11) UNIQUE NOT NULL
);
CREATE TABLE Funcionario (
    CodigoFuncionario INT PRIMARY KEY AUTO_INCREMENT,
    nome VARCHAR(100) NOT NULL,
    funcao VARCHAR(50) NOT NULL,
    cidade VARCHAR(100)
);
CREATE TABLE Pedido (
    CodigoPedido INT PRIMARY KEY AUTO_INCREMENT,
    dataPedido DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(50) NOT NULL DEFAULT 'PENDENTE',
    CodigoCliente INT NOT NULL, -- Adicionando FK para Cliente
    CodigoFuncionario INT,       -- Adicionando FK para Funcionario (Vendedor)
    FOREIGN KEY (CodigoCliente) REFERENCES Cliente(CodigoCliente),
    FOREIGN KEY (CodigoFuncionario) REFERENCES Funcionario(CodigoFuncionario)
);
CREATE TABLE ItemPedido (
    CodigoPedido INT NOT NULL,
    CodigoProduto INT NOT NULL,
    PrecoVenda DECIMAL(10, 2) NOT NULL CHECK (PrecoVenda >= 0),
    Qtde INT NOT NULL CHECK (Qtde > 0),
    PRIMARY KEY (CodigoPedido, CodigoProduto), -- Chave primária composta
    FOREIGN KEY (CodigoPedido) REFERENCES Pedido(CodigoPedido),
    FOREIGN KEY (CodigoProduto) REFERENCES Produto(CodigoProduto)
);
CREATE TABLE Auditoria (
    id INT PRIMARY KEY AUTO_INCREMENT,
    DataModificacao DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    nometabela VARCHAR(50) NOT NULL,
    historico TEXT
);
DELIMITER //
CREATE TRIGGER Produto_AI
AFTER INSERT ON Produto
FOR EACH ROW
BEGIN
    INSERT INTO Auditoria (nometabela, historico)
    VALUES (
        'Produto',
        CONCAT('INSERT: Novo Produto (', NEW.CodigoProduto, ') - Nome: ', NEW.nome)
    );
END;
//
DELIMITER ;
DELIMITER //
CREATE TRIGGER Produto_AU
AFTER UPDATE ON Produto
FOR EACH ROW
BEGIN
    INSERT INTO Auditoria (nometabela, historico)
    VALUES (
        'Produto',
        CONCAT('UPDATE: Produto (', OLD.CodigoProduto, ') - Nome Antigo: ', OLD.nome, ' -> Novo Nome: ', NEW.nome, ' - Estoque: ', OLD.qtde_estoque, ' -> ', NEW.qtde_estoque)
    );
END;
//
DELIMITER ;

DELIMITER //
CREATE TRIGGER Produto_AD
AFTER DELETE ON Produto
FOR EACH ROW
BEGIN
    INSERT INTO Auditoria (nometabela, historico)
    VALUES (
        'Produto',
        CONCAT('DELETE: Produto (', OLD.CodigoProduto, ') - Nome: ', OLD.nome)
    );
END;
//
DELIMITER ;

DELIMITER //
CREATE PROCEDURE InsertProduto (
    IN nome VARCHAR(100),
    IN descricao TEXT,
    IN qtde_estoque INT
)
BEGIN
    INSERT INTO Produto (nome, descricao, qtde_estoque)
    VALUES (nome, descricao, qtde_estoque);
END;
//
DELIMITER ;

DELIMITER //
CREATE PROCEDURE InsertCliente (
    IN nome VARCHAR(100),
    IN email VARCHAR(100),
    IN cpf CHAR(11)
)
BEGIN
    INSERT INTO Cliente (nome, email, cpf)
    VALUES (nome, email, cpf);
END;
//
DELIMITER ;

DELIMITER //
CREATE PROCEDURE InsertFuncionario (
    IN nome VARCHAR(100),
    IN funcao VARCHAR(50),
    IN cidade VARCHAR(100)
)
BEGIN
    INSERT INTO Funcionario (nome, funcao, cidade)
    VALUES (nome, funcao, cidade);
END;
//
DELIMITER ;

SET @carrinho_json = '[
    {"CodigoProduto": 101, "CodigoCliente": 1, "CodigoFuncionario": 5, "Qtde": 2},
    {"CodigoProduto": 205, "CodigoCliente": 1, "CodigoFuncionario": 5, "Qtde": 1}
]';
SELECT JSON_EXTRACT(@carrinho_json, '$[0].CodigoProduto') AS Produto_1;


DELIMITER //
CREATE PROCEDURE CriarPedidoCompleto (
    IN CodigoCliente INT,
    IN CodigoFuncionario INT,
    IN CarrinhoJSON JSON
)
BEGIN
    -- Variáveis de controle
    DECLARE indice INT DEFAULT 0;
    DECLARE total_itens INT;
    DECLARE CodigoProduto INT;
    DECLARE Qtde INT;
    DECLARE PrecoVenda DECIMAL(10, 2);
    DECLARE EstoqueAtual INT;
    DECLARE NovoPedidoID INT;
    DECLARE produto_existe INT;

    START TRANSACTION;

    INSERT INTO Pedido (CodigoCliente, CodigoFuncionario, status)
    VALUES (CodigoCliente, CodigoFuncionario, 'PROCESSANDO');

    SET NovoPedidoID = LAST_INSERT_ID();

    SET total_itens = JSON_LENGTH(CarrinhoJSON);

    WHILE v_indice < v_total_itens DO
        -- Extrai os dados do item atual
        SET CodigoProduto = JSON_EXTRACT(CarrinhoJSON, CONCAT('$[', indice, '].CodigoProduto'));
        SET Qtde = JSON_EXTRACT(CarrinhoJSON, CONCAT('$[', indice, '].Qtde'));

        SELECT COUNT(*) INTO produto_existe FROM Produto WHERE CodigoProduto = CodigoProduto;
        IF produto_existe = 0 THEN
            ROLLBACK;
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Erro: Produto não encontrado no carrinho.';
        END IF;

        SELECT qtde_estoque, preco_venda INTO EstoqueAtual, PrecoVenda 
        FROM Produto WHERE CodigoProduto = CodigoProduto FOR UPDATE; 

        -- Validação 3: Há estoque suficiente?
        IF EstoqueAtual < Qtde THEN
            ROLLBACK;
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Erro: Estoque insuficiente para um dos itens.';
        END IF;

        SET v_PrecoVenda = 10.00;

        INSERT INTO ItemPedido (CodigoPedido, CodigoProduto, PrecoVenda, Qtde)
        VALUES (NovoPedidoID, CodigoProduto, PrecoVenda, Qtde);

        -- 4. Atualiza o Estoque (Decrementa)
        UPDATE Produto
        SET qtde_estoque = qtde_estoque - Qtde
        WHERE CodigoProduto = CodigoProduto;

        -- Próximo item do carrinho
        SET indice = indice + 1;
    END WHILE;

    -- Se tudo correu bem, finaliza a Transação
    COMMIT;
END;
//
DELIMITER ;


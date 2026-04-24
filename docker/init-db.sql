-- =============================================================================
-- Bob's Used Books Classic - Script de inicializacao do banco de dados
--
-- Este script cria o banco e os dados iniciais para uso com docker compose.
-- O Entity Framework normalmente faz isso automaticamente, mas este script
-- permite usar o banco via SQL Server no Docker sem depender do EF initializer.
-- =============================================================================

USE master;
GO

IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'BookStoreClassic')
BEGIN
    CREATE DATABASE BookStoreClassic;
END
GO

USE BookStoreClassic;
GO

-- Tabela Customer
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Customer')
BEGIN
    CREATE TABLE Customer (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        Sub NVARCHAR(450) NOT NULL,
        UserName NVARCHAR(256),
        FirstName NVARCHAR(256),
        LastName NVARCHAR(256)
    );
    CREATE UNIQUE INDEX IX_Customer_Sub ON Customer(Sub);
END
GO

-- Tabela ReferenceData
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'ReferenceData')
BEGIN
    CREATE TABLE ReferenceData (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        Type INT NOT NULL,
        Value NVARCHAR(256) NOT NULL
    );

    SET IDENTITY_INSERT ReferenceData ON;

    INSERT INTO ReferenceData (Id, Type, Value) VALUES
        (1, 0, 'Hardcover'),
        (2, 0, 'Trade Paperback'),
        (3, 0, 'Mass Market Paperback'),
        (4, 1, 'New'),
        (5, 1, 'Like New'),
        (6, 1, 'Good'),
        (7, 1, 'Acceptable'),
        (8, 2, 'Biographies'),
        (9, 2, 'Children''s Books'),
        (10, 2, 'History'),
        (11, 2, 'Literature & Fiction'),
        (12, 2, 'Mystery, Thriller & Suspense'),
        (13, 2, 'Science Fiction & Fantasy'),
        (14, 2, 'Travel'),
        (15, 3, 'Arcadia Books'),
        (16, 3, 'Astral Publishing'),
        (17, 3, 'Moonlight Publishing'),
        (18, 3, 'Dreamscape Press'),
        (19, 3, 'Enchanted Library'),
        (20, 3, 'Fantasia House'),
        (21, 3, 'Horizon Books'),
        (22, 3, 'Infinity Press'),
        (23, 3, 'Paradigm Publishing'),
        (24, 3, 'Aurora Publishing');

    SET IDENTITY_INSERT ReferenceData OFF;
END
GO

-- Tabela Book
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Book')
BEGIN
    CREATE TABLE Book (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        Title NVARCHAR(256) NOT NULL,
        Author NVARCHAR(256),
        ISBN NVARCHAR(50),
        PublisherId INT NOT NULL,
        BookTypeId INT NOT NULL,
        GenreId INT NOT NULL,
        ConditionId INT NOT NULL,
        Price DECIMAL(18,2) NOT NULL,
        Quantity INT NOT NULL,
        Summary NVARCHAR(MAX),
        CoverImageUrl NVARCHAR(512),
        ThumbnailUrl NVARCHAR(512),
        CONSTRAINT FK_Book_Publisher FOREIGN KEY (PublisherId) REFERENCES ReferenceData(Id),
        CONSTRAINT FK_Book_BookType FOREIGN KEY (BookTypeId) REFERENCES ReferenceData(Id),
        CONSTRAINT FK_Book_Genre FOREIGN KEY (GenreId) REFERENCES ReferenceData(Id),
        CONSTRAINT FK_Book_Condition FOREIGN KEY (ConditionId) REFERENCES ReferenceData(Id)
    );

    SET IDENTITY_INSERT Book ON;

    INSERT INTO Book (Id, Title, Author, ISBN, PublisherId, BookTypeId, GenreId, ConditionId, Price, Quantity, Summary, CoverImageUrl, ThumbnailUrl) VALUES
        (1, '2020: The Apocalypse', 'Li Juan', '6556784356', 15, 1, 13, 5, 10.95, 25, NULL, '/Content/Images/coverimages/apocalypse.png', NULL),
        (2, 'Children Of Iron', 'Nikki Wolf', '7665438976', 16, 1, 11, 6, 13.95, 3, NULL, '/Content/Images/coverimages/childrenofiron.png', NULL),
        (3, 'Gold In The Dark', 'Richard Roe', '5442280765', 17, 1, 13, 5, 6.50, 10, NULL, '/Content/Images/coverimages/goldinthedark.png', NULL),
        (4, 'Leagues Of Smoke', 'Pat Candella', '4556789542', 18, 2, 11, 7, 3.00, 1, NULL, '/Content/Images/coverimages/leaguesofsmoke.png', NULL),
        (5, 'Alone With The Stars', 'Carlos Salazar', '4563358087', 19, 2, 12, 5, 15.95, 5, NULL, '/Content/Images/coverimages/alonewiththestars.png', NULL),
        (6, 'The Girl In The Polaroid', 'Terri Whitlock', '2354435678', 20, 1, 12, 6, 8.25, 2, NULL, '/Content/Images/coverimages/girlinthepolaroid.png', NULL),
        (7, '1001 Jokes', 'Mary Major', '6554789632', 21, 2, 11, 5, 13.95, 7, NULL, '/Content/Images/coverimages/1001jokes.png', NULL),
        (8, 'My Search For Meaning', 'Mateo Jackson', '4558786554', 22, 3, 8, 7, 5.00, 15, NULL, '/Content/Images/coverimages/mysearchformeaning.png', NULL);

    SET IDENTITY_INSERT Book OFF;
END
GO

-- Tabela Address
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Address')
BEGIN
    CREATE TABLE Address (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        CustomerId INT NOT NULL,
        FullName NVARCHAR(256),
        AddressLine1 NVARCHAR(256),
        AddressLine2 NVARCHAR(256),
        City NVARCHAR(256),
        State NVARCHAR(256),
        ZipCode NVARCHAR(20),
        IsDefault BIT NOT NULL DEFAULT 0,
        CONSTRAINT FK_Address_Customer FOREIGN KEY (CustomerId) REFERENCES Customer(Id)
    );
END
GO

-- Tabela ShoppingCart
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'ShoppingCart')
BEGIN
    CREATE TABLE ShoppingCart (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        CustomerId INT NOT NULL,
        CONSTRAINT FK_ShoppingCart_Customer FOREIGN KEY (CustomerId) REFERENCES Customer(Id)
    );
END
GO

-- Tabela ShoppingCartItem
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'ShoppingCartItem')
BEGIN
    CREATE TABLE ShoppingCartItem (
        Id INT IDENTITY(1,1),
        ShoppingCartId INT NOT NULL,
        BookId INT NOT NULL,
        Quantity INT NOT NULL,
        PRIMARY KEY (Id, ShoppingCartId),
        CONSTRAINT FK_ShoppingCartItem_ShoppingCart FOREIGN KEY (ShoppingCartId) REFERENCES ShoppingCart(Id),
        CONSTRAINT FK_ShoppingCartItem_Book FOREIGN KEY (BookId) REFERENCES Book(Id)
    );
END
GO

-- Tabela [Order]
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Order')
BEGIN
    CREATE TABLE [Order] (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        CustomerId INT NOT NULL,
        AddressId INT,
        OrderDate DATETIME NOT NULL DEFAULT GETDATE(),
        Status INT NOT NULL DEFAULT 0,
        Total DECIMAL(18,2) NOT NULL DEFAULT 0,
        CONSTRAINT FK_Order_Customer FOREIGN KEY (CustomerId) REFERENCES Customer(Id)
    );
END
GO

-- Tabela OrderItem
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'OrderItem')
BEGIN
    CREATE TABLE OrderItem (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        OrderId INT NOT NULL,
        BookId INT NOT NULL,
        Quantity INT NOT NULL,
        Price DECIMAL(18,2) NOT NULL,
        CONSTRAINT FK_OrderItem_Order FOREIGN KEY (OrderId) REFERENCES [Order](Id),
        CONSTRAINT FK_OrderItem_Book FOREIGN KEY (BookId) REFERENCES Book(Id)
    );
END
GO

-- Tabela Offer
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Offer')
BEGIN
    CREATE TABLE Offer (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        CustomerId INT NOT NULL,
        Title NVARCHAR(256) NOT NULL,
        Author NVARCHAR(256),
        ISBN NVARCHAR(50),
        PublisherId INT NOT NULL,
        BookTypeId INT NOT NULL,
        GenreId INT NOT NULL,
        ConditionId INT NOT NULL,
        Price DECIMAL(18,2) NOT NULL,
        Quantity INT NOT NULL,
        Summary NVARCHAR(MAX),
        CoverImageUrl NVARCHAR(512),
        ThumbnailUrl NVARCHAR(512),
        Status INT NOT NULL DEFAULT 0,
        CreatedDate DATETIME NOT NULL DEFAULT GETDATE(),
        CONSTRAINT FK_Offer_Customer FOREIGN KEY (CustomerId) REFERENCES Customer(Id),
        CONSTRAINT FK_Offer_Publisher FOREIGN KEY (PublisherId) REFERENCES ReferenceData(Id),
        CONSTRAINT FK_Offer_BookType FOREIGN KEY (BookTypeId) REFERENCES ReferenceData(Id),
        CONSTRAINT FK_Offer_Genre FOREIGN KEY (GenreId) REFERENCES ReferenceData(Id),
        CONSTRAINT FK_Offer_Condition FOREIGN KEY (ConditionId) REFERENCES ReferenceData(Id)
    );
END
GO

-- Tabela __MigrationHistory (necessaria para EF6 Code First)
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = '__MigrationHistory')
BEGIN
    CREATE TABLE __MigrationHistory (
        MigrationId NVARCHAR(150) NOT NULL PRIMARY KEY,
        ContextKey NVARCHAR(300) NOT NULL,
        Model VARBINARY(MAX) NOT NULL,
        ProductVersion NVARCHAR(32) NOT NULL
    );
END
GO

PRINT 'Database BookStoreClassic initialized successfully.';
GO

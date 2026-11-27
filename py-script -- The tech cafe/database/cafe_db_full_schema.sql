/*
  Cafe DB Full Schema (SQL Server)
  Compatible with current Flask project table names and queries:
  - Users
  - menubkp
  - Cart
  - Orders
  - OrderItems
  - contact_messages
  - feedback
*/

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF DB_ID(N'cafe_db') IS NULL
BEGIN
    CREATE DATABASE cafe_db;
END
GO

USE cafe_db;
GO

/* =========================
   USERS
   ========================= */
IF OBJECT_ID(N'dbo.Users', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Users
    (
        id            INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        name          NVARCHAR(120) NOT NULL,
        email         NVARCHAR(255) NOT NULL,
        password      NVARCHAR(255) NOT NULL,
        phone         NVARCHAR(20) NULL,
        is_active     BIT NOT NULL CONSTRAINT DF_Users_is_active DEFAULT (1),
        created_at    DATETIME2(0) NOT NULL CONSTRAINT DF_Users_created_at DEFAULT (SYSDATETIME()),
        updated_at    DATETIME2(0) NOT NULL CONSTRAINT DF_Users_updated_at DEFAULT (SYSDATETIME())
    );

    CREATE UNIQUE INDEX UX_Users_email ON dbo.Users(email);
END
GO

/* =========================
   MENU (menubkp)
   ========================= */
IF OBJECT_ID(N'dbo.menubkp', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.menubkp
    (
        id             INT IDENTITY(1,1) NOT NULL PRIMARY KEY,

        -- App/templates may use any of these name columns
        item_name      NVARCHAR(150) NULL,
        name           NVARCHAR(150) NULL,
        title          NVARCHAR(150) NULL,

        -- App/templates may use any of these category columns
        type           NVARCHAR(60) NULL,
        category       NVARCHAR(60) NULL,
        category_name  NVARCHAR(60) NULL,

        description    NVARCHAR(1000) NULL,
        desc_text      NVARCHAR(1000) NULL,

        price          DECIMAL(10,2) NOT NULL,

        -- App/templates may use any of these image columns
        image_url      NVARCHAR(300) NULL,
        image          NVARCHAR(300) NULL,
        image_path     NVARCHAR(300) NULL,
        image_name     NVARCHAR(300) NULL,
        file_name      NVARCHAR(300) NULL,
        filename       NVARCHAR(300) NULL,
        img            NVARCHAR(300) NULL,

        is_active      BIT NOT NULL CONSTRAINT DF_menubkp_is_active DEFAULT (1),
        created_at     DATETIME2(0) NOT NULL CONSTRAINT DF_menubkp_created_at DEFAULT (SYSDATETIME()),
        updated_at     DATETIME2(0) NOT NULL CONSTRAINT DF_menubkp_updated_at DEFAULT (SYSDATETIME()),

        CONSTRAINT CK_menubkp_price_nonneg CHECK (price >= 0)
    );

    CREATE INDEX IX_menubkp_type ON dbo.menubkp(type);
    CREATE INDEX IX_menubkp_category ON dbo.menubkp(category);
    CREATE INDEX IX_menubkp_is_active ON dbo.menubkp(is_active);
END
GO

/* =========================
   CART
   ========================= */
IF OBJECT_ID(N'dbo.Cart', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Cart
    (
        id            INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        user_id       INT NULL,
        item_id       INT NOT NULL,
        quantity      INT NOT NULL,
        session_id    UNIQUEIDENTIFIER NULL,
        created_at    DATETIME2(0) NOT NULL CONSTRAINT DF_Cart_created_at DEFAULT (SYSDATETIME()),
        updated_at    DATETIME2(0) NOT NULL CONSTRAINT DF_Cart_updated_at DEFAULT (SYSDATETIME()),

        CONSTRAINT CK_Cart_quantity_pos CHECK (quantity > 0),

        CONSTRAINT FK_Cart_Users
            FOREIGN KEY (user_id) REFERENCES dbo.Users(id)
            ON DELETE SET NULL,

        CONSTRAINT FK_Cart_Menu
            FOREIGN KEY (item_id) REFERENCES dbo.menubkp(id)
            ON DELETE NO ACTION
    );

    CREATE INDEX IX_Cart_user_id ON dbo.Cart(user_id);
    CREATE INDEX IX_Cart_session_id ON dbo.Cart(session_id);
    CREATE INDEX IX_Cart_item_id ON dbo.Cart(item_id);
END
GO

/* =========================
   ORDERS
   ========================= */
IF OBJECT_ID(N'dbo.Orders', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Orders
    (
        id             INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        user_id        INT NOT NULL,
        total_amount   DECIMAL(12,2) NOT NULL,
        status         NVARCHAR(30) NOT NULL CONSTRAINT DF_Orders_status DEFAULT (N'placed'),
        order_date     DATETIME2(0) NOT NULL CONSTRAINT DF_Orders_order_date DEFAULT (SYSDATETIME()),
        created_at     DATETIME2(0) NOT NULL CONSTRAINT DF_Orders_created_at DEFAULT (SYSDATETIME()),
        updated_at     DATETIME2(0) NOT NULL CONSTRAINT DF_Orders_updated_at DEFAULT (SYSDATETIME()),

        CONSTRAINT CK_Orders_total_nonneg CHECK (total_amount >= 0),
        CONSTRAINT CK_Orders_status CHECK (status IN (N'placed', N'confirmed', N'preparing', N'dispatched', N'delivered', N'cancelled')),

        CONSTRAINT FK_Orders_Users
            FOREIGN KEY (user_id) REFERENCES dbo.Users(id)
            ON DELETE NO ACTION
    );

    CREATE INDEX IX_Orders_user_id ON dbo.Orders(user_id);
    CREATE INDEX IX_Orders_order_date ON dbo.Orders(order_date DESC);
    CREATE INDEX IX_Orders_status ON dbo.Orders(status);
END
GO

/* =========================
   ORDER ITEMS
   ========================= */
IF OBJECT_ID(N'dbo.OrderItems', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.OrderItems
    (
        id            INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        order_id      INT NOT NULL,
        item_id       INT NOT NULL,
        quantity      INT NOT NULL,
        price         DECIMAL(10,2) NOT NULL,
        created_at    DATETIME2(0) NOT NULL CONSTRAINT DF_OrderItems_created_at DEFAULT (SYSDATETIME()),

        CONSTRAINT CK_OrderItems_quantity_pos CHECK (quantity > 0),
        CONSTRAINT CK_OrderItems_price_nonneg CHECK (price >= 0),

        CONSTRAINT FK_OrderItems_Orders
            FOREIGN KEY (order_id) REFERENCES dbo.Orders(id)
            ON DELETE CASCADE,

        CONSTRAINT FK_OrderItems_Menu
            FOREIGN KEY (item_id) REFERENCES dbo.menubkp(id)
            ON DELETE NO ACTION
    );

    CREATE INDEX IX_OrderItems_order_id ON dbo.OrderItems(order_id);
    CREATE INDEX IX_OrderItems_item_id ON dbo.OrderItems(item_id);
END
GO

/* =========================
   CONTACT MESSAGES
   ========================= */
IF OBJECT_ID(N'dbo.contact_messages', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.contact_messages
    (
        id            INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        name          NVARCHAR(150) NOT NULL,
        email         NVARCHAR(255) NOT NULL,
        message       NVARCHAR(2000) NOT NULL,
        created_at    DATETIME2(0) NOT NULL CONSTRAINT DF_contact_messages_created_at DEFAULT (SYSDATETIME())
    );

    CREATE INDEX IX_contact_messages_email ON dbo.contact_messages(email);
    CREATE INDEX IX_contact_messages_created_at ON dbo.contact_messages(created_at DESC);
END
GO

/* =========================
   FEEDBACK
   ========================= */
IF OBJECT_ID(N'dbo.feedback', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.feedback
    (
        id            INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        name          NVARCHAR(150) NOT NULL,
        rating        INT NOT NULL,
        feedback      NVARCHAR(2000) NOT NULL,
        created_at    DATETIME2(0) NOT NULL CONSTRAINT DF_feedback_created_at DEFAULT (SYSDATETIME()),

        CONSTRAINT CK_feedback_rating_range CHECK (rating BETWEEN 1 AND 5)
    );

    CREATE INDEX IX_feedback_created_at ON dbo.feedback(created_at DESC);
END
GO

/* =========================
   UPDATE TIMESTAMP TRIGGERS
   ========================= */

IF OBJECT_ID(N'dbo.trg_Users_set_updated_at', N'TR') IS NULL
EXEC(N'
CREATE TRIGGER dbo.trg_Users_set_updated_at
ON dbo.Users
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE u
    SET updated_at = SYSDATETIME()
    FROM dbo.Users u
    INNER JOIN inserted i ON u.id = i.id;
END
');
GO

IF OBJECT_ID(N'dbo.trg_menubkp_set_updated_at', N'TR') IS NULL
EXEC(N'
CREATE TRIGGER dbo.trg_menubkp_set_updated_at
ON dbo.menubkp
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE m
    SET updated_at = SYSDATETIME()
    FROM dbo.menubkp m
    INNER JOIN inserted i ON m.id = i.id;
END
');
GO

IF OBJECT_ID(N'dbo.trg_Cart_set_updated_at', N'TR') IS NULL
EXEC(N'
CREATE TRIGGER dbo.trg_Cart_set_updated_at
ON dbo.Cart
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE c
    SET updated_at = SYSDATETIME()
    FROM dbo.Cart c
    INNER JOIN inserted i ON c.id = i.id;
END
');
GO

IF OBJECT_ID(N'dbo.trg_Orders_set_updated_at', N'TR') IS NULL
EXEC(N'
CREATE TRIGGER dbo.trg_Orders_set_updated_at
ON dbo.Orders
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE o
    SET updated_at = SYSDATETIME()
    FROM dbo.Orders o
    INNER JOIN inserted i ON o.id = i.id;
END
');
GO

/* =========================
   OPTIONAL SEED DATA
   ========================= */
IF NOT EXISTS (SELECT 1 FROM dbo.menubkp)
BEGIN
    INSERT INTO dbo.menubkp (item_name, type, category, description, price, image_url)
    VALUES
        (N'Cold Coffee', N'beverages', N'beverages', N'Chilled blended coffee', 120.00, N'm1.jpg'),
        (N'Cappuccino', N'beverages', N'beverages', N'Classic hot cappuccino', 140.00, N'm2.jpg'),
        (N'Cafe Sandwich', N'sandwiches', N'food', N'Grilled veg sandwich', 180.00, N'm3.jpg'),
        (N'Chocolate Brownie', N'desserts', N'dessert', N'Warm brownie slice', 160.00, N'm4.jpg');
END
GO

PRINT 'cafe_db schema is ready.';
GO

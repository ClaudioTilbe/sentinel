CREATE TABLE [security].[Permissions]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [Code] NVARCHAR(128) NOT NULL,
    [Name] NVARCHAR(256) NOT NULL,
    [Description] NVARCHAR(1024) NULL,
    [Module] NVARCHAR(64) NOT NULL,

    CONSTRAINT [PK_Permissions]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [UQ_Permissions_Code]
        UNIQUE ([Code]),

    CONSTRAINT [CK_Permissions_Code]
        CHECK (LEN(TRIM([Code])) > 0),

    CONSTRAINT [CK_Permissions_Name]
        CHECK (LEN(TRIM([Name])) > 0),

    CONSTRAINT [CK_Permissions_Module]
        CHECK (LEN(TRIM([Module])) > 0)
);
GO

CREATE NONCLUSTERED INDEX [IX_Permissions_Module]
    ON [security].[Permissions] ([Module], [Code]);
GO
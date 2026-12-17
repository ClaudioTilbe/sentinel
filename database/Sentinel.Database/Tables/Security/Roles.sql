CREATE TABLE [security].[Roles]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [Name] NVARCHAR(128) NOT NULL,
    [Description] NVARCHAR(1024) NULL,

    [IsSystem] BIT NOT NULL
        CONSTRAINT [DF_Roles_IsSystem] DEFAULT (0),

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_Roles_IsEnabled] DEFAULT (1),

    [CreatedAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_Roles_CreatedAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    CONSTRAINT [PK_Roles]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [UQ_Roles_Name]
        UNIQUE ([Name]),

    CONSTRAINT [CK_Roles_Name]
        CHECK (LEN(TRIM([Name])) > 0)
);
GO
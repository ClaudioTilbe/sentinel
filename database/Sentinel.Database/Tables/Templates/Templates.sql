CREATE TABLE [templates].[Templates]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [Name] NVARCHAR(128) NOT NULL,
    [DisplayName] NVARCHAR(256) NOT NULL,
    [Description] NVARCHAR(1024) NULL,

    [Version] INT NOT NULL
        CONSTRAINT [DF_Templates_Version] DEFAULT (1),

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_Templates_IsEnabled] DEFAULT (1),

    [CreatedAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_Templates_CreatedAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    [UpdatedAtUtc] DATETIME2(7) NULL,

    CONSTRAINT [PK_Templates]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [UQ_Templates_Name]
        UNIQUE ([Name]),

    CONSTRAINT [CK_Templates_Name]
        CHECK (LEN(TRIM([Name])) > 0),

    CONSTRAINT [CK_Templates_DisplayName]
        CHECK (LEN(TRIM([DisplayName])) > 0),

    CONSTRAINT [CK_Templates_Version]
        CHECK ([Version] > 0),

    CONSTRAINT [CK_Templates_UpdatedAtUtc]
        CHECK (
            [UpdatedAtUtc] IS NULL
            OR [UpdatedAtUtc] >= [CreatedAtUtc]
        )
);
GO
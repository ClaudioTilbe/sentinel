CREATE TABLE [monitoring].[Hosts]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [Name] NVARCHAR(128) NOT NULL,
    [DisplayName] NVARCHAR(256) NOT NULL,
    [Description] NVARCHAR(1024) NULL,

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_Hosts_IsEnabled]
        DEFAULT (1),

    [CreatedAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_Hosts_CreatedAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    CONSTRAINT [PK_Hosts]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [UQ_Hosts_Name]
        UNIQUE ([Name]),

    CONSTRAINT [CK_Hosts_Name]
        CHECK (LEN(TRIM([Name])) > 0),

    CONSTRAINT [CK_Hosts_DisplayName]
        CHECK (LEN(TRIM([DisplayName])) > 0)
);
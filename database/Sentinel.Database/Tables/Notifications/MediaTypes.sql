CREATE TABLE [notifications].[MediaTypes]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [CredentialId] BIGINT NULL,
    [Name] NVARCHAR(128) NOT NULL,
    [Description] NVARCHAR(1024) NULL,
    [ChannelType] INT NOT NULL,
    [ParametersJson] NVARCHAR(MAX) NULL,

    [MaxAttempts] INT NOT NULL
        CONSTRAINT [DF_MediaTypes_MaxAttempts]
        DEFAULT (3),

    [RetryIntervalSeconds] INT NOT NULL
        CONSTRAINT [DF_MediaTypes_RetryIntervalSeconds]
        DEFAULT (60),

    [TimeoutSeconds] INT NOT NULL
        CONSTRAINT [DF_MediaTypes_TimeoutSeconds]
        DEFAULT (30),

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_MediaTypes_IsEnabled]
        DEFAULT (1),

    [CreatedAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_MediaTypes_CreatedAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    [UpdatedAtUtc] DATETIME2(7) NULL,

    CONSTRAINT [PK_MediaTypes]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_MediaTypes_Credentials]
        FOREIGN KEY ([CredentialId])
        REFERENCES [security].[Credentials] ([Id]),

    CONSTRAINT [UQ_MediaTypes_Name]
        UNIQUE ([Name]),

    CONSTRAINT [CK_MediaTypes_Name]
        CHECK (LEN(TRIM([Name])) > 0),

    CONSTRAINT [CK_MediaTypes_ChannelType]
        CHECK ([ChannelType] IN (1, 2, 3, 4, 5, 6)),

    CONSTRAINT [CK_MediaTypes_ParametersJson]
        CHECK (
            [ParametersJson] IS NULL
            OR ISJSON([ParametersJson]) = 1
        ),

    CONSTRAINT [CK_MediaTypes_MaxAttempts]
        CHECK ([MaxAttempts] BETWEEN 1 AND 20),

    CONSTRAINT [CK_MediaTypes_RetryIntervalSeconds]
        CHECK ([RetryIntervalSeconds] > 0),

    CONSTRAINT [CK_MediaTypes_TimeoutSeconds]
        CHECK ([TimeoutSeconds] > 0),

    CONSTRAINT [CK_MediaTypes_UpdatedAtUtc]
        CHECK (
            [UpdatedAtUtc] IS NULL
            OR [UpdatedAtUtc] >= [CreatedAtUtc]
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_MediaTypes_CredentialId]
    ON [notifications].[MediaTypes] ([CredentialId])
    WHERE [CredentialId] IS NOT NULL;
GO
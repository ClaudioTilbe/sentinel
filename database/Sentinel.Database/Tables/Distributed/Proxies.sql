CREATE TABLE [distributed].[Proxies]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,

    [RegistrationId] UNIQUEIDENTIFIER NOT NULL
        CONSTRAINT [DF_Proxies_RegistrationId]
        DEFAULT (NEWID()),

    [CredentialId] BIGINT NULL,
    [Name] NVARCHAR(128) NOT NULL,
    [DisplayName] NVARCHAR(256) NOT NULL,
    [Description] NVARCHAR(1024) NULL,
    [Address] NVARCHAR(255) NULL,
    [Port] INT NULL,
    [Mode] INT NOT NULL,
    [SoftwareVersion] NVARCHAR(64) NULL,

    [Status] INT NOT NULL
        CONSTRAINT [DF_Proxies_Status] DEFAULT (0),

    [HeartbeatIntervalSeconds] INT NOT NULL
        CONSTRAINT [DF_Proxies_HeartbeatIntervalSeconds]
        DEFAULT (30),

    [ConfigurationVersion] BIGINT NOT NULL
        CONSTRAINT [DF_Proxies_ConfigurationVersion]
        DEFAULT (1),

    [AppliedConfigurationVersion] BIGINT NULL,
    [LastSeenAtUtc] DATETIME2(7) NULL,
    [LastConfigurationSyncAtUtc] DATETIME2(7) NULL,

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_Proxies_IsEnabled] DEFAULT (1),

    [CreatedAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_Proxies_CreatedAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    [UpdatedAtUtc] DATETIME2(7) NULL,

    CONSTRAINT [PK_Proxies]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [UQ_Proxies_RegistrationId]
        UNIQUE ([RegistrationId]),

    CONSTRAINT [UQ_Proxies_Name]
        UNIQUE ([Name]),

    CONSTRAINT [FK_Proxies_Credentials]
        FOREIGN KEY ([CredentialId])
        REFERENCES [security].[Credentials] ([Id]),

    CONSTRAINT [CK_Proxies_Name]
        CHECK (LEN(TRIM([Name])) > 0),

    CONSTRAINT [CK_Proxies_DisplayName]
        CHECK (LEN(TRIM([DisplayName])) > 0),

    CONSTRAINT [CK_Proxies_Address]
        CHECK (
            [Address] IS NULL
            OR LEN(TRIM([Address])) > 0
        ),

    CONSTRAINT [CK_Proxies_Port]
        CHECK (
            [Port] IS NULL
            OR [Port] BETWEEN 1 AND 65535
        ),

    CONSTRAINT [CK_Proxies_Mode]
        CHECK ([Mode] IN (1, 2)),

    CONSTRAINT [CK_Proxies_PassiveEndpoint]
        CHECK (
            [Mode] <> 2
            OR (
                [Address] IS NOT NULL
                AND [Port] IS NOT NULL
            )
        ),

    CONSTRAINT [CK_Proxies_Status]
        CHECK ([Status] IN (0, 1, 2, 3)),

    CONSTRAINT [CK_Proxies_HeartbeatIntervalSeconds]
        CHECK ([HeartbeatIntervalSeconds] > 0),

    CONSTRAINT [CK_Proxies_ConfigurationVersion]
        CHECK ([ConfigurationVersion] > 0),

    CONSTRAINT [CK_Proxies_AppliedConfigurationVersion]
        CHECK (
            [AppliedConfigurationVersion] IS NULL
            OR [AppliedConfigurationVersion]
                BETWEEN 1 AND [ConfigurationVersion]
        ),

    CONSTRAINT [CK_Proxies_UpdatedAtUtc]
        CHECK (
            [UpdatedAtUtc] IS NULL
            OR [UpdatedAtUtc] >= [CreatedAtUtc]
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_Proxies_Status]
    ON [distributed].[Proxies]
    (
        [Status],
        [LastSeenAtUtc]
    )
    WHERE [IsEnabled] = 1;
GO

CREATE NONCLUSTERED INDEX [IX_Proxies_CredentialId]
    ON [distributed].[Proxies] ([CredentialId])
    WHERE [CredentialId] IS NOT NULL;
GO
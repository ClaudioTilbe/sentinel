CREATE TABLE [distributed].[AgentRegistrations]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [HostId] BIGINT NOT NULL,

    [RegistrationId] UNIQUEIDENTIFIER NOT NULL
        CONSTRAINT [DF_AgentRegistrations_RegistrationId]
        DEFAULT (NEWID()),

    [CredentialId] BIGINT NULL,
    [MachineName] NVARCHAR(255) NULL,
    [OperatingSystem] NVARCHAR(256) NULL,
    [Architecture] NVARCHAR(64) NULL,
    [SoftwareVersion] NVARCHAR(64) NULL,

    [Status] INT NOT NULL
        CONSTRAINT [DF_AgentRegistrations_Status]
        DEFAULT (0),

    [HeartbeatIntervalSeconds] INT NOT NULL
        CONSTRAINT [DF_AgentRegistrations_HeartbeatIntervalSeconds]
        DEFAULT (30),

    [ConfigurationVersion] BIGINT NOT NULL
        CONSTRAINT [DF_AgentRegistrations_ConfigurationVersion]
        DEFAULT (1),

    [AppliedConfigurationVersion] BIGINT NULL,
    [LastSeenAtUtc] DATETIME2(7) NULL,
    [LastConfigurationSyncAtUtc] DATETIME2(7) NULL,

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_AgentRegistrations_IsEnabled]
        DEFAULT (1),

    [RegisteredAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_AgentRegistrations_RegisteredAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    [UpdatedAtUtc] DATETIME2(7) NULL,

    CONSTRAINT [PK_AgentRegistrations]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [UQ_AgentRegistrations_HostId]
        UNIQUE ([HostId]),

    CONSTRAINT [UQ_AgentRegistrations_RegistrationId]
        UNIQUE ([RegistrationId]),

    CONSTRAINT [FK_AgentRegistrations_Hosts]
        FOREIGN KEY ([HostId])
        REFERENCES [monitoring].[Hosts] ([Id]),

    CONSTRAINT [FK_AgentRegistrations_Credentials]
        FOREIGN KEY ([CredentialId])
        REFERENCES [security].[Credentials] ([Id]),

    CONSTRAINT [CK_AgentRegistrations_Status]
        CHECK ([Status] IN (0, 1, 2, 3)),

    CONSTRAINT [CK_AgentRegistrations_HeartbeatIntervalSeconds]
        CHECK ([HeartbeatIntervalSeconds] > 0),

    CONSTRAINT [CK_AgentRegistrations_ConfigurationVersion]
        CHECK ([ConfigurationVersion] > 0),

    CONSTRAINT [CK_AgentRegistrations_AppliedConfigurationVersion]
        CHECK (
            [AppliedConfigurationVersion] IS NULL
            OR [AppliedConfigurationVersion]
                BETWEEN 1 AND [ConfigurationVersion]
        ),

    CONSTRAINT [CK_AgentRegistrations_UpdatedAtUtc]
        CHECK (
            [UpdatedAtUtc] IS NULL
            OR [UpdatedAtUtc] >= [RegisteredAtUtc]
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_AgentRegistrations_Status]
    ON [distributed].[AgentRegistrations]
    (
        [Status],
        [LastSeenAtUtc]
    )
    WHERE [IsEnabled] = 1;
GO

CREATE NONCLUSTERED INDEX [IX_AgentRegistrations_CredentialId]
    ON [distributed].[AgentRegistrations] ([CredentialId])
    WHERE [CredentialId] IS NOT NULL;
GO
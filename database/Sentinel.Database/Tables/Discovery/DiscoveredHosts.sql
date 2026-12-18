CREATE TABLE [discovery].[DiscoveredHosts]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [DiscoveryRuleId] BIGINT NOT NULL,
    [HostId] BIGINT NULL,
    [IpAddress] NVARCHAR(45) NOT NULL,
    [DnsName] NVARCHAR(255) NULL,
    [MacAddress] NVARCHAR(17) NULL,
    [SystemName] NVARCHAR(255) NULL,
    [SystemDescription] NVARCHAR(2048) NULL,

    [Status] INT NOT NULL
        CONSTRAINT [DF_DiscoveredHosts_Status]
        DEFAULT (0),

    [ConsecutiveFailures] INT NOT NULL
        CONSTRAINT [DF_DiscoveredHosts_ConsecutiveFailures]
        DEFAULT (0),

    [FirstSeenAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_DiscoveredHosts_FirstSeenAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    [LastSeenAtUtc] DATETIME2(7) NOT NULL,
    [LastCheckedAtUtc] DATETIME2(7) NOT NULL,
    [LastStatusChangeAtUtc] DATETIME2(7) NULL,
    [ImportedAtUtc] DATETIME2(7) NULL,

    CONSTRAINT [PK_DiscoveredHosts]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_DiscoveredHosts_DiscoveryRules]
        FOREIGN KEY ([DiscoveryRuleId])
        REFERENCES [discovery].[DiscoveryRules] ([Id]),

    CONSTRAINT [FK_DiscoveredHosts_Hosts]
        FOREIGN KEY ([HostId])
        REFERENCES [monitoring].[Hosts] ([Id]),

    CONSTRAINT [UQ_DiscoveredHosts_RuleId_IpAddress]
        UNIQUE ([DiscoveryRuleId], [IpAddress]),

    CONSTRAINT [UQ_DiscoveredHosts_RuleId_Id]
        UNIQUE ([DiscoveryRuleId], [Id]),

    CONSTRAINT [CK_DiscoveredHosts_IpAddress]
        CHECK (LEN(TRIM([IpAddress])) > 0),

    CONSTRAINT [CK_DiscoveredHosts_Status]
        CHECK ([Status] IN (0, 1, 2)),

    CONSTRAINT [CK_DiscoveredHosts_ConsecutiveFailures]
        CHECK ([ConsecutiveFailures] >= 0),

    CONSTRAINT [CK_DiscoveredHosts_ObservationDates]
        CHECK (
            [LastSeenAtUtc] >= [FirstSeenAtUtc]
            AND [LastCheckedAtUtc] >= [LastSeenAtUtc]
        ),

    CONSTRAINT [CK_DiscoveredHosts_StatusChange]
        CHECK (
            [LastStatusChangeAtUtc] IS NULL
            OR (
                [LastStatusChangeAtUtc] >= [FirstSeenAtUtc]
                AND [LastStatusChangeAtUtc]
                    <= [LastCheckedAtUtc]
            )
        ),

    CONSTRAINT [CK_DiscoveredHosts_ImportConsistency]
        CHECK (
            (
                [HostId] IS NULL
                AND [ImportedAtUtc] IS NULL
            )
            OR
            (
                [HostId] IS NOT NULL
                AND [ImportedAtUtc] IS NOT NULL
                AND [ImportedAtUtc] >= [FirstSeenAtUtc]
            )
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_DiscoveredHosts_RuleId_Status]
    ON [discovery].[DiscoveredHosts]
    (
        [DiscoveryRuleId],
        [Status]
    )
    INCLUDE ([IpAddress], [LastSeenAtUtc]);
GO

CREATE NONCLUSTERED INDEX [IX_DiscoveredHosts_HostId]
    ON [discovery].[DiscoveredHosts] ([HostId])
    WHERE [HostId] IS NOT NULL;
GO

CREATE NONCLUSTERED INDEX [IX_DiscoveredHosts_LastSeenAtUtc]
    ON [discovery].[DiscoveredHosts] ([LastSeenAtUtc]);
GO